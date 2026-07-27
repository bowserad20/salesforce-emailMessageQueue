/**
 * -----------------------------------------------------------------------------------------------
 *  Plain data carrier for a single email send failure, passed to IEmailQueueLogger implementations.
 * -----------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-07-27
 * -----------------------------------------------------------------------------------------------
 */
public class EmailQueueLogEntry {

    public String className;
    public String methodName;
    public Id recordId;
    public Id userId;
    public String message;

    public EmailQueueLogEntry(String className, String methodName, Id recordId, Id userId, String message) {
        this.className = className;
        this.methodName = methodName;
        this.recordId = recordId;
        this.userId = userId;
        this.message = message;
    }
}
