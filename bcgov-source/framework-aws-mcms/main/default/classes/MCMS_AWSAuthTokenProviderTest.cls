@isTest
private class MCMS_AWSAuthTokenProviderTest {
    @isTest
    static void getAccessTokenExpired_Test() {
        // given
        // Set up mock callout response
        String mockAccessToken = 'mock_access_token';
        String mockResponseBody = '{"access_token":"' + mockAccessToken + '"}';
        Test.setMock(HttpCalloutMock.class, new MCMS_AWSAuthTokenProviderMock(mockResponseBody,200));

        // when
        Test.startTest();
        String accessToken = MCMS_AWSAuthTokenProvider.getAccessToken(false);
        Test.stopTest();

        // Then
        System.assertEquals(mockAccessToken, accessToken,'The accessToken returned from MCMS_AWSAuthTokenProvider.getAccessToken is different from the mockAccessToken');
    }

        // Mock HTTP callout response class
    private class MCMS_AWSAuthTokenProviderMock implements HttpCalloutMock {
        private String mockResponseBody;
        private Integer statusCode;

        public MCMS_AWSAuthTokenProviderMock(String mockResponseBody, Integer statusCode) {
            this.mockResponseBody = mockResponseBody;
            this.statusCode = statusCode;
        }

        public HTTPResponse respond(HTTPRequest request) {

            HTTPResponse response = new HTTPResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setBody(this.mockResponseBody);
            response.setStatusCode(this.statusCode);

            return response;
        }
    }
    
}