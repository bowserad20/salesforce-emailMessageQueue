//Represents a single email to send using the SendEmailBatch class. Exposed to Flows as an Apex-defined data type
public class BatchEmailMessage {
    
    @AuraEnabled
    public String templateName;

    @AuraEnabled
    public Id whoId;

    @AuraEnabled
    public Id whatId;

    @AuraEnabled
    public Boolean saveAsActivity;

    @AuraEnabled
    public Id orgWideEmailAddressId;

    @AuraEnabled
    public String additionalRecipients;
}