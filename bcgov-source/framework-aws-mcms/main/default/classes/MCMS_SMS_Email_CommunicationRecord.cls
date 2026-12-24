public without sharing class MCMS_SMS_Email_CommunicationRecord 
{   
    Public static String MCMS_Input ='MCMS_Input';
/**************************************************************************************************************
* @Author:      Accenture
* @Date:        13-02-2024
* @Description: createCommunicationRecord is used create new instance of the communication record 
* @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]
***************************************************************************************************************/
   /* public static MCMS_Communication__c createCommunicationRecord(PCR_SendMailHelper.RecipientsByMergeFields rMrgFlds, String fromAddress){
        MCMS_Communication__c commObj = new MCMS_Communication__c();
        try{
            commObj.Parent_Id__c = rMrgFlds.recId; // DHSOPR-8028
            commObj.Delivery_Status__c = MCMS_SMS_Email_Constant.STATUS_SENT;
            commObj.Communication_Channel__c = MCMS_SMS_Email_Constant.COMMCHANNEL;
            commObj.Communication_Type__c = MCMS_SMS_Email_Constant.COMMTYPE;
            commObj.Program_Name__c	= MCMS_SMS_Email_Constant.PROGRAMNAME;
            commObj.Sender_Email__c	= fromAddress; // DHSOPR-11881
            Boolean preserveTemplateSubject = rMrgFlds.preserveTemplateSubject == true;
            if(rMrgFlds.isManual){
                commObj.Type__c = PCR_Constants.MANUAL;
                commObj.Subject__c = !preserveTemplateSubject ? (PCR_Constants.RESEND_MAIL + rMrgFlds.subject) : rMrgFlds.subject;
            }
            else{
                commObj.Type__c = PCR_Constants.AUTOMATED;
                commObj.Subject__c = rMrgFlds.subject;               
            }
            commObj.Recipient_Email__c = rMrgFlds.recipients[0];
            
        }catch(Exception ex){
            LogService.logAndPublish('MCMS_SMS_Email_CommunicationRecord', 'createCommunicationRecord', null, ex);
        }
        return commObj;
    }
    */
    /**************************************************************************************************************
* @Author:      Accenture
* @Date:        13-02-2024
* @Description: updateCommunicationMCMSId is used update MCMSId of the communication record
* @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]
***************************************************************************************************************/
  /*  public static MCMS_Communication__c updateCommunicationMCMSId(String response, Id commId)
    {
        String mcmsId;
        try{
            Map<String, Object> jsonResponse = (Map<String, Object>)JSON.deserializeUntyped(response);
            mcmsId = (String)jsonResponse.get(MCMS_SMS_Email_Constant.MCMSID);
        }catch(Exception ex){
            LogService.logAndPublish('createCommunicationRecord', 'insertResponseData', null, ex);
        }
        return new MCMS_Communication__c(Id=commId,MCMSId__c=mcmsId);
    }
    */
/**************************************************************************************************************
* @Author:      Accenture
* @Date:        13-02-2024
* @Description: updateResponseData is used update the record 
* @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

***************************************************************************************************************/
    
    public static void updateResponseData(String inbReq)
    {
        
        try{
            
            MCMS_InboundReqWrapper inbCall =  (MCMS_InboundReqWrapper) System.JSON.deserialize(inbReq, MCMS_InboundReqWrapper.class);
            MCMS_CommunicationSelector commSel = new MCMS_CommunicationSelector();
            MCMS_Communication__c commObj = commSel.selectByCommId(inbCall.messageId);
            
            if(commObj != null && inbCall.body.callbackType!= null){
                commObj.Delivery_Status__c = inbCall.body.callbackType;
                commObj.Description__c = inbCall.body.callbackDetail;
                commObj.Delivery_Date_Time__c=convertGMT(inbCall.created);
            }
            update commObj;
        }catch(Exception ex){
            LogService.logAndPublish('MCMS_SMS_Email_CommunicationRecord', 'updateResponseData', null, ex);
        }
        
    }
/**************************************************************************************************************
    * @Author:      Accenture
    * @Date:        13-02-2024
    * @Description: convertGMT convert the string to DateTime 
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/
    public static DateTime convertGMT(String strUtc){
        strUtc = strUtc.split('\\.')[0];
        strUtc = strUtc.split('T')[0] + ' ' + strUtc.split('T')[1];
        Datetime dtimeUtc = Datetime.valueOfGMT(strUtc);
        return dtimeUtc;
    }
    
}