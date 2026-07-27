# Email Queue via Platform Events

A small Salesforce package that lets Flows (and beyond) send batches of templated emails
asynchronously, without blocking on `Messaging.sendEmail` or worrying about governor limits in
the calling transaction.

Emails can be initiated via Invocable action, allowing compatibility with:
- Flows
- REST API
- Agentforce Agents
- Headless 360 MCPs

## Why

Sending email directly from a Flow or a synchronous Apex transaction ties the caller to Salesforce's
per-transaction email limits and to whatever latency the mail send takes. This can lead to CPU Limit, Row Lock, and other errors.

In general system design, a Message Queue would be used to decouple the "decide to send an email" request from the "actually send it" logic. This package achieves that design on Salesforce using a Platform Event: the caller publishes one
lightweight event per email and returns immediately, and an Apex handler processes the events and sends the real email.

## How it works

```
Flow / Apex
    │  BatchEmailMessage records
    ▼
SendEmailBatch.sendBatchEmailsInvocable()
    │  publishes one Send_Email__e per message
    ▼
Send_Email__e (Platform Event)
    │  after insert
    ▼
SendEmailEventTrigger → SendEmailEventHandler.handleAfterInsert()
    │  resolves EmailTemplate + OrgWideEmailAddress, builds Messaging.SingleEmailMessage
    ▼
Messaging.sendEmail(emails, false)
    │  failures only
    ▼
IEmailQueueLogger (pluggable)
```

- **`SendEmailBatch`** — `@InvocableMethod` entry point for Flows. Takes a list of jobs, each
  containing a list of `BatchEmailMessage`, and publishes one `Send_Email__e` event per message.
- **`Send_Email__e`** — the platform event. Fields: `Template_Name__c`, `Who_Id__c`, `What_Id__c`,
  `Save_As_Activity__c`, `Org_Wide_Email_Address_Id__c`, `Additional_Recipients__c`.
- **`SendEmailEventTrigger` / `SendEmailEventHandler`** — resolve the email template by name
  (matches either `DeveloperName` or `Name`), build a `Messaging.SingleEmailMessage` per event, and
  send them in bulk via a single `Messaging.sendEmail` call. Failures are handed off to a logger
  instead of throwing, so one bad message doesn't sink the batch.

## Configuration

Everything a consuming org needs to customize lives on the `Email_Queue_Settings__mdt` custom
metadata "Default" record (Setup → Custom Metadata Types → Email Queue Settings → Manage Records) —
no Apex changes required:

| Field | Purpose |
|---|---|
| `Default_Org_Wide_Email__c` | Address of the `OrgWideEmailAddress` used when an event doesn't set `Org_Wide_Email_Address_Id__c`. Must match an existing, verified org-wide address. Leave blank to fall back to the running user's default sender. |
| `Error_Logger_Class__c` | Fully-qualified name of an Apex class implementing `IEmailQueueLogger`, used to record send failures. Leave blank to use `DefaultEmailQueueLogger` (writes to debug logs). |

### Plugging in your own error logging

Implement `IEmailQueueLogger`:

```apex
public class MyOrgsLogger implements IEmailQueueLogger {
    public void log(List<EmailQueueLogEntry> entries) {
        // write to your own log object, Nebula Logger, a platform event, etc.
    }
}
```

Set `Error_Logger_Class__c` on the `Email_Queue_Settings__mdt.Default` record to `MyOrgsLogger`,
and `SendEmailEventHandler` will route send failures there instead of `DefaultEmailQueueLogger`.

## Deploying

```
sf project deploy start --manifest manifest/package.xml
```

or, from source:

```
sf project deploy start --source-dir force-app
```

After deploying, set `Default_Org_Wide_Email__c` on the `Email_Queue_Settings__mdt.Default` record
if you want a default sender other than the running user.

## Unit Testing

`TestSendEmailBatch` covers the invocable → platform event → trigger → send pipeline, including
the failure-logging path via a `testLogger` seam (`@TestVisible` static field on
`SendEmailEventHandler`) that lets tests capture logged failures without configuring a real
`Error_Logger_Class__c`.

```
sf apex run test --class-names TestSendEmailBatch --result-format human
```

## Current Limitations

- Template resolution matches on `EmailTemplate.DeveloperName` or `Name`; if two templates share a
  name across folders, the handler's SOQL query has no way to disambiguate.
- Does not circumvent the org's daily email limits. If this limit is reached, the emails will fail and be logged.
