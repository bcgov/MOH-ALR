@isTest
public class MCMS_SMS_Email_IntegrationLayerTest {
    @isTest
    public static void sendSMSTest()
    {
        //Given
        //Create a record
        MCMS_SMS_Email_Wrapper.SMSInputWrapper input = new MCMS_SMS_Email_Wrapper.SMSInputWrapper();
        input.toPhone = '+11223312233';
        input.body = 'this is test message';
        String mockResponse1 = '{"mcmsId":"ed9b299b-7a68-4e8d-8d5c-c90086f9f3ca","channel":"sms","statusCode":"200","messageId":"","tags":""}';
        String result = '';
        
        //When
        //Run EMPI Load Refresh Scheduled job
        Test.startTest();
        MockSMSEmailResponseGenerator mock = new MockSMSEmailResponseGenerator();
        Test.setMock(HttpCalloutMock.class, mock);
        mock.setResponse(mockResponse1);
        result = MCMS_SMS_Email_IntegrationLayer.sendSMS(input);
        Test.stopTest();
        Map<String, Object> jsonResponse = (Map<String, Object>)JSON.deserializeUntyped(result);
        
        //Then
        //Scheduled job is executed 
        System.assertEquals('200', jsonResponse.get('statusCode'), 'SMS Failed');
        System.assertEquals(mockResponse1, result, 'SMS Failed');
    }
    
    @isTest
    public static void sendEmailTest()
    {
        //Given
        //Create a record
        MCMS_SMS_Email_Wrapper.EmailInputWrapper input = new MCMS_SMS_Email_Wrapper.EmailInputWrapper();
        input.toAddress = new List<String>{'test@test.com'};
            input.subject = 'Test Email';
        input.body = 'This is test email';
        String mockResponse1 = '{"mcmsId":"65b9df24-2c30-48f3-b274-3c1991051854","channel":"email","statusCode":"200","messageId":"","tags":"","filteredOptOut":{"to":[],"cc":[],"bcc":[],"hasFilter":false}}';
        HttpResponse result;
        
        //When
        //Run EMPI Load Refresh Scheduled job
        Test.startTest();
        MockSMSEmailResponseGenerator mock = new MockSMSEmailResponseGenerator();
        Test.setMock(HttpCalloutMock.class, mock);
        mock.setResponse(mockResponse1);
        result = MCMS_SMS_Email_IntegrationLayer.sendEmails(input);
        Test.stopTest();
        Map<String, Object> jsonResponse = (Map<String, Object>)JSON.deserializeUntyped(result.getBody());
        
        //Then
        // Scheduled job is executed
        Assert.areEqual(200, result.getStatusCode(), 'Email Failed.');
        Assert.areEqual('200', jsonResponse.get('statusCode'), 'Email Failed.');
        Assert.areEqual(mockResponse1, result.getBody(), 'Email Failed');
    }
    
    private class MockSMSEmailResponseGenerator implements HttpCalloutMock 
    {
        private String response;
        public void setResponse(String response) 
        { 
            this.response = response; 
        }
        
        // Implement this interface method
        public HTTPResponse respond(HTTPRequest req) 
        {
            // Optionally, only send a mock response for a specific endpoint
            // and method.
            System.assertEquals('POST', req.getMethod());
            // Create a fake response
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/json; charset=utf-8');
            res.setBody(response);
            res.setStatusCode(200);
            return res;
        }
    }
}