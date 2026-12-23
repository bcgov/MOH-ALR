public class MCMS_AWSAuthTokenProvider {
    public static String getAccessToken(Boolean tokenExpired) {
        
        Cache.OrgPartition orgPart = Cache.Org.getPartition(MCMS_SMS_Email_Constant.PARTITION);
        //Retrieve Access Token and Expiry from Org cache
        String accessToken = (String) orgPart.get(MCMS_SMS_Email_Constant.TOKEN);
        DateTime expiry = (DateTime) orgPart.get(MCMS_SMS_Email_Constant.EXPIRY);
        //Check if access token is Null/Expired. Get the access token only when its expired or calling for the first time
        if (!String.isBlank(accessToken) && expiry != null && expiry > System.now() && !tokenExpired) {
            return accessToken;
        }
        
        String payload = MCMS_SMS_Email_Constant.CLIENTID + EncodingUtil.urlEncode(MCMS_SMS_Email_Constant.CREDENTIALUSERNAME, MCMS_SMS_Email_Constant.UTF) + MCMS_SMS_Email_Constant.GRANTTYPECLIENTCRED;
        MCMS_SMS_Email_Wrapper.RequestWrapper rWrapper = new MCMS_SMS_Email_Wrapper.RequestWrapper();
        rWrapper.endpoint = MCMS_SMS_Email_Constant.AWSAUTHTOKEN;
        rWrapper.method = MCMS_SMS_Email_Constant.POST;
        rWrapper.contentType = MCMS_SMS_Email_Constant.APPLICATIONFORMURLCODED;
        rWrapper.body = payload;

        HttpResponse response = MCMS_SMS_Email_Utility.getResponse(rWrapper);
        
        if (response.getStatusCode() != 200) {
            return null;
        }
        Map<String, Object> jsonResponse = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
        if(!jsonResponse.isEmpty() && jsonResponse.containsKey(MCMS_SMS_Email_Constant.ACCESSTOKEN)){
            accessToken = (String) jsonResponse.get(MCMS_SMS_Email_Constant.ACCESSTOKEN);
            //Storing Access Token and Expiry to Org cache
            orgPart.put(MCMS_SMS_Email_Constant.TOKEN, accessToken);
            orgPart.put(MCMS_SMS_Email_Constant.EXPIRY, System.now().addSeconds(MCMS_SMS_Email_Constant.TOKEN_EXPIRY_TIME));
        } 
        return accessToken;
    }
}
