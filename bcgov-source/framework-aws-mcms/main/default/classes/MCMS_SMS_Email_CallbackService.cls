/*********************************************************************************************************
* Class Name: MCMS_SMS_Email_CallbackService
* Purpose: Used to make inbound calls to update MCMS_Communication records about the mail delivery
* Created By: Accenture
* Created For: Created As part of DHSOPR-8237
* ********************************************************************************************************/

@RestResource(UrlMapping='/comm/update/*')
global without sharing class MCMS_SMS_Email_CallbackService {
    @HttpPost
    global static void updateClientCommunications() {
        Savepoint sp = Database.setSavepoint();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        try {
            String request = req.requestBody.toString();            
            MCMS_SMS_Email_CommunicationRecord.updateResponseData(request);
        }
        catch (Exception e) {
            Database.rollback(sp);
            LogService.logAndPublish('MCMS_SMS_Email_CallbackService', 'updateClientCommunications', null, e);
        }
    }
}