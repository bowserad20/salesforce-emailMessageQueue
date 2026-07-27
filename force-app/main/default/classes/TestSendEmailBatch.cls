/**
 * -----------------------------------------------------------------------------------------------
 *  Tests SendEmailBatch's invocable entry point end to end: publishing a Send_Email__e event,
 *  the SendEmailEventTrigger/SendEmailEventHandler pipeline sending the resulting email, and the
 *  IEmailQueueLogger failure-reporting path.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-07-27
 * -----------------------------------------------------------------------------------------------
 */
@isTest
private class TestSendEmailBatch {

    private class CapturingLogger implements IEmailQueueLogger {
        public List<EmailQueueLogEntry> captured = new List<EmailQueueLogEntry>();
        public void log(List<EmailQueueLogEntry> entries) {
            captured.addAll(entries);
        }
    }

    @TestSetup
    static void setup() {
        insert new Contact(LastName = 'Test Contact', Email = 'test.contact@example.com');

        Folder emailFolder = [SELECT Id FROM Folder WHERE DeveloperName = 'unfiled$public' LIMIT 1];
        insert new EmailTemplate(
            FolderId = emailFolder.Id,
            Name = 'Test Send Email Batch Template',
            DeveloperName = 'Test_Send_Email_Batch_Template',
            TemplateType = 'text',
            Subject = 'Test Subject',
            Body = 'Test Body'
        );
    }

    @isTest
    static void sendBatchEmailsInvocable_publishesOneEventPerMessage() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        BatchEmailMessage message = new BatchEmailMessage();
        message.templateName = 'Test_Send_Email_Batch_Template';
        message.whoId = contact.Id;
        message.saveAsActivity = false;

        SendEmailBatch.BatchEmailJob job = new SendEmailBatch.BatchEmailJob();
        job.messages = new List<BatchEmailMessage>{ message };

        Test.startTest();
        SendEmailBatch.sendBatchEmailsInvocable(new List<SendEmailBatch.BatchEmailJob>{ job });
        Test.stopTest();

        System.assertEquals(1, Limits.getEmailInvocations(), 'Expected exactly one email to be sent for the single published event.');
    }

    @isTest
    static void handleAfterInsert_logsFailureWhenTemplateCannotBeResolved() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];
        CapturingLogger logger = new CapturingLogger();
        SendEmailEventHandler.testLogger = logger;

        BatchEmailMessage message = new BatchEmailMessage();
        message.templateName = 'Nonexistent_Template';
        message.whoId = contact.Id;
        message.saveAsActivity = false;

        SendEmailBatch.BatchEmailJob job = new SendEmailBatch.BatchEmailJob();
        job.messages = new List<BatchEmailMessage>{ message };

        Test.startTest();
        SendEmailBatch.sendBatchEmailsInvocable(new List<SendEmailBatch.BatchEmailJob>{ job });
        Test.stopTest();

        System.assertEquals(1, logger.captured.size(), 'Expected the unresolved template to produce exactly one logged failure.');
        System.assertEquals(contact.Id, logger.captured[0].recordId, 'Logged failure should reference the target contact.');
    }

    @isTest
    static void getLogger_fallsBackToDefaultEmailQueueLoggerWhenUnconfigured() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        BatchEmailMessage message = new BatchEmailMessage();
        message.templateName = 'Nonexistent_Template';
        message.whoId = contact.Id;

        SendEmailBatch.BatchEmailJob job = new SendEmailBatch.BatchEmailJob();
        job.messages = new List<BatchEmailMessage>{ message };

        Test.startTest();
        SendEmailBatch.sendBatchEmailsInvocable(new List<SendEmailBatch.BatchEmailJob>{ job });
        Test.stopTest();

        // No assertion beyond "does not throw" — this exercises DefaultEmailQueueLogger's
        // debug-log path when Error_Logger_Class__c is left unconfigured.
    }
}
