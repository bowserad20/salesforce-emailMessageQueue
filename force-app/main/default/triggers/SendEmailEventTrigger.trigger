/**
 * -------------------------------------------------------------------------------------------------
 * Trigger for Send_Email__e platform event.
 * Delegates email sending to SendEmailEventHandler.
 * -------------------------------------------------------------------------------------------------
 * @author Alex Bowser
 * @created 2026-04-09
 * @systemLayer Invocation
 * -------------------------------------------------------------------------------------------------
 * @changes
 * -------------------------------------------------------------------------------------------------
 */
trigger SendEmailEventTrigger on Send_Email__e (after insert) {
    SendEmailEventHandler.handleAfterInsert(Trigger.new);
}
