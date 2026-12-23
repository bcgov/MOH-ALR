public class MCMS_SMS_Email_IntegrationLayer{
    
    /**************************************************************************************************************
    * @Author:      Prakhar Srivastava 
    * @Date:        24-01-20
    * @Description: sendSMS is used send SMS to phone using AWS endpoint 
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/
    
    public static String sendSMS(MCMS_SMS_Email_Wrapper.SMSInputWrapper input) {
        return MCMS_SMS_Email_Service.sendSMS(input.toPhone, input.body, input.fromPhone);
    } 
    /**************************************************************************************************************
    * @Author:      Accenture
    * @Date:        24-02-09
    * @Description: sendEmail is used send Email to email address using AWS endpoint 
    * @Revision(s): 2026-11-20 - DHSOPR-21186 - Nikhil Jeenru - Updated email response handling
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/
    public static HttpResponse sendEmails(MCMS_SMS_Email_Wrapper.EmailInputWrapper input) {
        HttpResponse response = MCMS_SMS_Email_Service.sendEmail(input.messageId, input.toAddress, input.subject, input.body, input.fromAddress);
        return response;
    }
    
}
