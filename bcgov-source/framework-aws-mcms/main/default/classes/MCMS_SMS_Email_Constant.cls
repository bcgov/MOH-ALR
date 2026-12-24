public with sharing class MCMS_SMS_Email_Constant 
{
    public static final string SMSENDPOINT = 'callout:MCMS_SMS_Endpoint';
    public static final string POST = 'POST';
    public static final string CONTENTTYPE = 'Content-Type';
    public static final string APPLICATIONJSON = 'application/json';
    public static final string AUTHORIZATION = 'Authorization';
    public static final string BEARER = 'Bearer ';
    public static final string EMAILENDPOINT = 'callout:MCMS_Email_Endpoint';
    public static final string HTML = 'html';
    public static final string PARTITION = 'local.MCMSPartition';
    public static final string TOKEN = 'token';
    public static final string EXPIRY = 'expiry';
    public static final string AWSAUTHTOKEN = 'callout:MCMS_AWSAuthToken';
    public static final string APPLICATIONFORMURLCODED = 'application/x-www-form-urlencoded';
    public static final string CLIENTID = 'client_id=';
    public static final string CREDENTIALUSERNAME = '{!$Credential.Username}';
    public static final string UTF = 'UTF-8';
    public static final string GRANTTYPECLIENTCRED = '&grant_type=client_credentials';
    public static final string ACCESSTOKEN = 'access_token';
    public static final string MOCKACCESSTOKEN = 'mock_access_token';
    public static final string MCMSID ='mcmsId';
    public static final string STATUS_SENT ='Sent';
    public static final string STATUS_DELIVERED ='Delivered';
    public static final string STATUS_DELIVERY ='Delivery';
    public static final string PROGRAMNAME ='HCR';
    public static final string COMMTYPE ='Attachment Case';
    public static final string COMMCHANNEL ='Email';  
    public static final string UTCDATEFORMAT='yyyy-MM-dd\'T\'HH:mm:ss';
    public static final string UTCDATEZONE='America/New_York';
    public static final string ATTACHMENT_CASE='Attachment_Case';
    public static final Integer TOKEN_EXPIRY_TIME = 3300;
    public static final String ATTACHMENT_CASE_TASK_RECORDTYPEID = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(ATTACHMENT_CASE).getRecordTypeId();
    @TestVisible
    public static Boolean fireMCMSCommTrigger = TRUE;
}