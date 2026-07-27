/**
 * -----------------------------------------------------------------------------------------------
 *  Reads consumer-configurable defaults for the email queue from the Email_Queue_Settings__mdt
 *  "Default" custom metadata record. Consumers customize behavior by editing that record instead
 *  of modifying Apex.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-07-27
 * -----------------------------------------------------------------------------------------------
 */
public with sharing class EmailQueueSettings {

    private static Email_Queue_Settings__mdt settingsRecord {
        get {
            if (settingsRecord == null) {
                settingsRecord = Email_Queue_Settings__mdt.getInstance('Default');
            }
            return settingsRecord;
        }
        set;
    }

    /**
     * @description Address of the OrgWideEmailAddress to use when a Send_Email__e event does not
     *              specify Org_Wide_Email_Address_Id__c. Configured via the Default_Org_Wide_Email__c
     *              field on the Email_Queue_Settings__mdt "Default" record.
     */
    public static String getDefaultOrgWideEmailAddress() {
        return settingsRecord?.Default_Org_Wide_Email__c;
    }

    /**
     * @description Fully-qualified name of the consumer-provided IEmailQueueLogger implementation
     *              to use for logging send failures, configured via the Error_Logger_Class__c field
     *              on the Email_Queue_Settings__mdt "Default" record. Blank falls back to
     *              DefaultEmailQueueLogger.
     */
    public static String getErrorLoggerClassName() {
        return settingsRecord?.Error_Logger_Class__c;
    }
}
