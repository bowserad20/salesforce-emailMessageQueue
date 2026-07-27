/**
 * -----------------------------------------------------------------------------------------------
 *  Handles Send_Email__e platform events by building and sending Messaging.SingleEmailMessage
 *  instances. Send failures are reported to an IEmailQueueLogger — see EmailQueueSettings and
 *  DefaultEmailQueueLogger for how consumers configure the default org-wide email address and
 *  plug in their own logging.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-04-09
 * @testclass TestSendEmailBatch
 * -----------------------------------------------------------------------------------------------
 * @changes
 *  2026-07-27  Replaced hardcoded default org-wide email and ApexDebugLog dependency with
 *              consumer-configurable Email_Queue_Settings__mdt and IEmailQueueLogger.
 * -----------------------------------------------------------------------------------------------
 */
public without sharing class SendEmailEventHandler {

    @TestVisible
    private static IEmailQueueLogger testLogger;

    public static void handleAfterInsert(List<Send_Email__e> events) {

        Map<String, Id> templateNameToIdMap = getTemplateIdMap(events);
        Id defaultOrgWideEmailId = getDefaultOrgWideEmailId();

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        for (Send_Email__e event : events) {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(event.Who_Id__c);
            email.setWhatId(event.What_Id__c);
            email.setTemplateId(templateNameToIdMap.get(event.Template_Name__c));
            email.setSaveAsActivity(event.Save_As_Activity__c ?? false);
            email.setOrgWideEmailAddressId(event.Org_Wide_Email_Address_Id__c ?? defaultOrgWideEmailId);
            if (event.Additional_Recipients__c != null) {
                email.setToAddresses(event.Additional_Recipients__c.deleteWhitespace().split(','));
            }
            emails.add(email);
        }

        Messaging.SendEmailResult[] results = Messaging.sendEmail(emails, false);
        List<EmailQueueLogEntry> failures = new List<EmailQueueLogEntry>();
        for (Integer i = 0; i < results.size(); i++) {
            Messaging.SendEmailResult result = results[i];
            if (!result.isSuccess()) {
                Messaging.SendEmailError err = result.getErrors()[0];
                Messaging.SingleEmailMessage email = emails[i];
                failures.add(new EmailQueueLogEntry('SendEmailEventHandler', 'handleAfterInsert', email.getWhatId() ?? err.getTargetObjectId(), UserInfo.getUserId(), err.getMessage()));
            }
        }
        if (!failures.isEmpty()) {
            getLogger().log(failures);
        }
    }

    /**
     * @description Resolves the Id of the default OrgWideEmailAddress from the address configured
     *              on Email_Queue_Settings__mdt.Default. Returns null if unconfigured or the
     *              configured address doesn't match an existing OrgWideEmailAddress.
     */
    private static Id getDefaultOrgWideEmailId() {
        String address = EmailQueueSettings.getDefaultOrgWideEmailAddress();
        if (String.isBlank(address)) {
            return null;
        }
        OrgWideEmailAddress[] matches = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :address LIMIT 1];
        return matches.isEmpty() ? null : matches[0].Id;
    }

    /**
     * @description Resolves the IEmailQueueLogger to report send failures to: the class named by
     *              Email_Queue_Settings__mdt.Default.Error_Logger_Class__c if configured and
     *              instantiable, otherwise DefaultEmailQueueLogger.
     */
    private static IEmailQueueLogger getLogger() {
        if (testLogger != null) {
            return testLogger;
        }
        String loggerClassName = EmailQueueSettings.getErrorLoggerClassName();
        if (String.isNotBlank(loggerClassName)) {
            Type loggerType = Type.forName(loggerClassName);
            if (loggerType != null) {
                Object instance = loggerType.newInstance();
                if (instance instanceof IEmailQueueLogger) {
                    return (IEmailQueueLogger) instance;
                }
            }
        }
        return new DefaultEmailQueueLogger();
    }

    private static Map<String, Id> getTemplateIdMap(List<Send_Email__e> events) {
        Set<String> templateNames = new Set<String>();
        for (Send_Email__e event : events) {
            if (String.isNotBlank(event.Template_Name__c)) {
                templateNames.add(event.Template_Name__c);
            }
        }

        Map<String, Id> templateNameToIdMap = new Map<String, Id>();
        if (!templateNames.isEmpty()) {
            for (EmailTemplate template : [
                SELECT Id, DeveloperName, Name
                FROM EmailTemplate
                WHERE DeveloperName IN :templateNames
                   OR Name IN :templateNames
            ]) {
                templateNameToIdMap.put(template.DeveloperName, template.Id);
                templateNameToIdMap.put(template.Name, template.Id);
            }
        }
        return templateNameToIdMap;
    }
}
