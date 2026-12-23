public inherited sharing class MCMS_SMS_Email_Utility {
    
    public static HttpResponse getResponse(MCMS_SMS_Email_Wrapper.RequestWrapper requestWrapper){

        HttpRequest request = new HttpRequest();
        request.setEndpoint(requestWrapper.endpoint);
        request.setMethod(requestWrapper.method);
        request.setHeader(MCMS_SMS_Email_Constant.CONTENTTYPE, requestWrapper.contentType);
        if(requestWrapper.authorization != null){
          request.setHeader(MCMS_SMS_Email_Constant.AUTHORIZATION,requestWrapper.authorization );  
        }
        request.setBody(requestWrapper.body);
        
        HttpResponse response = new Http().send(request);
        return response;
    }
}