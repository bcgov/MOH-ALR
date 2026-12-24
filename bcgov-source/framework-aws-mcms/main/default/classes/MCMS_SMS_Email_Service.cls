public class MCMS_SMS_Email_Service {
    
    /**************************************************************************************************************
    * @Author:      Prakhar Srivastava 
    * @Date:        24-01-20
    * @Description: sendSMS is used send SMS to phone using AWS endpoint 
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/
    
    public static String sendSMS(String toPhone, String body, String fromPhone) {
        
        String messageId = '';
        String accessToken = MCMS_AWSAuthTokenProvider.getAccessToken(false);
        
        MCMS_SMS_Email_Wrapper.SmsLoadWrapper smsload = new MCMS_SMS_Email_Wrapper.SmsLoadWrapper();
        MCMS_SMS_Email_Wrapper.SMS sms = new MCMS_SMS_Email_Wrapper.SMS();
        
        sms.to = toPhone; 
		sms.body = body; 
        
        smsload.from_x = fromPhone; 
		smsload.messageId = messageId; 
		smsload.sms = sms;
        
        String payload = Json.serialize(smsload);
		payload = payload.replaceAll('"from_x":', '"from":');
        
        MCMS_SMS_Email_Wrapper.RequestWrapper rWrapper = new MCMS_SMS_Email_Wrapper.RequestWrapper();
        rWrapper.endpoint = MCMS_SMS_Email_Constant.SMSENDPOINT;
        rWrapper.method = MCMS_SMS_Email_Constant.POST;
        rWrapper.contentType = MCMS_SMS_Email_Constant.APPLICATIONJSON;
        rWrapper.authorization = MCMS_SMS_Email_Constant.BEARER + accessToken;
        rWrapper.body = payload;
       
        // Send the request
        HttpResponse response = MCMS_SMS_Email_Utility.getResponse(rWrapper);
        return response.getBody();
    }   
      
    /**************************************************************************************************************
    * @Author:      Accenture 
    * @Date:        24-02-09
    * @Description: sendEmails is used send Email to email address using AWS endpoint 
    * @Revision(s): 2026-11-20 - DHSOPR-21186 - Nikhil Jeenru - Updated return type to HTTPResponse.
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/
    
    public static HttpResponse sendEmail(String recId ,List<String> toAddress, String subject, String body, String fromAddress) {
        String accessToken='';
        String messageId = recId;
        String bodyType = MCMS_SMS_Email_Constant.HTML;
         if(Test.isRunningTest()){
           accessToken = MCMS_SMS_Email_Constant.MOCKACCESSTOKEN;
         }else{
           accessToken = MCMS_AWSAuthTokenProvider.getAccessToken(false);
         }
       
        MCMS_SMS_Email_Wrapper.EmailLoadWrapper eload = new MCMS_SMS_Email_Wrapper.EmailLoadWrapper();
        MCMS_SMS_Email_Wrapper.Email email = new MCMS_SMS_Email_Wrapper.Email();
        
        email.to = toAddress; 
		email.body = body; 
		email.subject = subject; 
		email.bodyType = bodyType;
        
        eload.from_x = fromAddress; 
		eload.messageId = messageId; 
		eload.email = email;
        
        String payload = Json.serialize(eload);
        payload = payload.replaceAll('"from_x":', '"from":');
        
        MCMS_SMS_Email_Wrapper.RequestWrapper rWrapper = new MCMS_SMS_Email_Wrapper.RequestWrapper();
        rWrapper.endpoint = MCMS_SMS_Email_Constant.EMAILENDPOINT;
        rWrapper.method = MCMS_SMS_Email_Constant.POST;
        rWrapper.contentType = MCMS_SMS_Email_Constant.APPLICATIONJSON;
        rWrapper.authorization = MCMS_SMS_Email_Constant.BEARER + accessToken;
        rWrapper.body = payload;

        // Send the request
        HttpResponse response = MCMS_SMS_Email_Utility.getResponse(rWrapper);
        return response;
    }    
   
}
