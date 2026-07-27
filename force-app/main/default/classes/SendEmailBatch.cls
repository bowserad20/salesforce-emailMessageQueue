/**
 * -----------------------------------------------------------------------------------------------
 *  Invocable entry point for Flows to enqueue templated emails via the Send_Email__e platform
 *  event. Each BatchEmailMessage is published as a separate event and processed asynchronously
 *  by SendEmailEventTrigger / SendEmailEventHandler.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2025-12-18
 * @testclass TestSendEmailBatch
 * -----------------------------------------------------------------------------------------------
 * @changes
 *  2026-04-09  Replaced Database.Batchable implementation with platform event publishing.
 * -----------------------------------------------------------------------------------------------
 */
public with sharing class SendEmailBatch {

    /**
     * @description Invocable entry point for Flows to send many templated emails.
     *              Publishes one Send_Email__e event per message; delivery and error logging
     *              are handled by SendEmailEventTrigger.
     * @param jobs Collection of BatchEmailJob inputs from Flow containing messages to send.
     */
    @InvocableMethod(label='Send Batch Emails' description='Send many emails via platform events' category='Email')
    public static void sendBatchEmailsInvocable(List<BatchEmailJob> jobs) {
        List<Send_Email__e> events = new List<Send_Email__e>();
        for (BatchEmailJob job : jobs) {
            for (BatchEmailMessage msg : job.messages) {
                events.add(new Send_Email__e(
                    Template_Name__c = msg.templateName,
                    Who_Id__c = msg.whoId,
                    What_Id__c = msg.whatId,
                    Save_As_Activity__c = msg.saveAsActivity ?? false,
                    Org_Wide_Email_Address_Id__c = msg.orgWideEmailAddressId,
                    Additional_Recipients__c = msg.additionalRecipients
                ));
            }
        }
        if (!events.isEmpty()) {
            EventBus.publish(events);
        }
    }

    /**
     * @description Invocable input wrapper for sendBatchEmailsInvocable.
     */
    public class BatchEmailJob {
        @InvocableVariable(label='Messages' required=true description='A collection of BatchEmailMessage objects, where each represents an email to send')
        public List<BatchEmailMessage> messages;
    }
}
