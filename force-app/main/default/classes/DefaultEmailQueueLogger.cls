/**
 * -----------------------------------------------------------------------------------------------
 *  Fallback IEmailQueueLogger used when no Error_Logger_Class__c is configured on the
 *  Email_Queue_Settings__mdt "Default" record. Writes failures to debug logs only; consumers who
 *  need persisted, queryable logs should provide their own implementation.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-07-27
 * -----------------------------------------------------------------------------------------------
 */
public class DefaultEmailQueueLogger implements IEmailQueueLogger {

    public void log(List<EmailQueueLogEntry> entries) {
        for (EmailQueueLogEntry entry : entries) {
            System.debug(
                LoggingLevel.ERROR,
                entry.className + '.' + entry.methodName + ' failed for record ' + entry.recordId + ': ' + entry.message
            );
        }
    }
}
