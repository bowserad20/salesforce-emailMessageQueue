/**
 * -----------------------------------------------------------------------------------------------
 *  Implement this interface to plug your own error logging (e.g. a platform event, a custom log
 *  object, Nebula Logger, etc.) into the email queue. Register your implementation by setting its
 *  fully-qualified name on Error_Logger_Class__c of the Email_Queue_Settings__mdt "Default" record.
 *  If left unconfigured, DefaultEmailQueueLogger is used instead.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-07-27
 * -----------------------------------------------------------------------------------------------
 */
public interface IEmailQueueLogger {
    void log(List<EmailQueueLogEntry> entries);
}
