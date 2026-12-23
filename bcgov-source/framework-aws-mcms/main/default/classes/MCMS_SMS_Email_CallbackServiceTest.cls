/**************************************************************************************************************
    * @Author:      Accenture
    * @Date:        13-02-2024
    * @Description: updateResponseData is used to test MCMS_SMS_Email_CommunicationRecord,MCMS_SMS_Email_CallbackService
    * @Revision(s): [Date] - [User Stroy] - [Developer] - [Description]

    ***************************************************************************************************************/

@isTest
public class MCMS_SMS_Email_CallbackServiceTest {
    @testSetup
    static void creatCommunicationRecords(){
        Date dob = Date.newInstance(1990, 12, 12);
        String phn = '9' + String.valueOf(873010200L);
        Account patient = TestDataFactory_PrimaryCare.createAccount('Patient', 'TestPCN', 'WaitListTool', phn, dob, false);
        patient.EMPI_Verified__pc = PCR_Constants.EMPI_VERIFIED_STATUS;
        Insert patient;
        
        Case cs = new Case();        
        cs.AccountId =patient.id;
        insert cs;
        
        MCMS_Communication__c commObj = new MCMS_Communication__c();  
        commObj.MCMSId__c = '6f7bd239-c555-44ea-b3e2-fc135fa15a44';
        commObj.Case__c = cs.Id;
        commObj.Delivery_Status__c = 'Sent';
        commObj.Communication_Channel__c='Email';
        commObj.Communication_Type__c='Attachment Case';
        commObj.Program_Name__c	='HCR'; 
        insert commObj;
        
    }
    @isTest
    static void commUpdateTest(){
        // Given
        MCMS_Communication__c commObj =[Select id, Delivery_Status__c,MCMSId__c from MCMS_Communication__c limit 1];
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/comm/update';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{"mcmsid":"6f7bd239-c555-44ea-b3e2-fc135fa15a44", "messageId":"'+commObj.Id+'","created": "2023-04-28T21:33:47.942Z","body":{"destination": "joe@phsa.ca","callbackType": "Delivery"}}');
        RestContext.request = req;
        RestContext.response = res;
		
        //When
        // Call REST resource method
        Test.startTest();
        MCMS_SMS_Email_CallbackService.updateClientCommunications();
        Test.stopTest();
        
        // Then
        MCMS_Communication__c updcommObj =[Select id, Delivery_Status__c,MCMSId__c from MCMS_Communication__c limit 1];
        Assert.areEqual(updcommObj.Delivery_Status__c,'Delivery','Status updated');
    }
    @isTest
    static void commUpdateTestException(){
        // Given
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/comm/update';
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = res;
        
        //When
        // Call REST resource method
        Test.startTest();
        MCMS_SMS_Email_CallbackService.updateClientCommunications();
        Test.stopTest();
        
        // Then
        MCMS_Communication__c commObj =[Select id, Delivery_Status__c,MCMSId__c from MCMS_Communication__c limit 1];
        Assert.areEqual(commObj.Delivery_Status__c,'Sent','Exception occured, Status not updated');
    }
    
  /**
 * @Author:     Accenture
 * @Date:       17-11-2026
 * @Purpose:    Test method for updateCommunicationMCMSId.
 *              Verifies that the MCMS Id is retrieved from a valid JSON respons and populated on the MCMS Communication record.
 */
    @isTest
    static void udateCommunicationMCMSIdTest(){
        // Given
    	MCMS_Communication__c commObj = [Select id, Delivery_Status__c,MCMSId__c from MCMS_Communication__c limit 1];
        String expectedMcmsId = 'MCMS-12345';
        String response = '{"mcmsId":"' + expectedMcmsId + '"}';
    
        // When
        MCMS_Communication__c result =
            MCMS_SMS_Email_CommunicationRecord.updateCommunicationMCMSId(
                response,
                commObj.Id
            );
    
        // Then
        Assert.areEqual(
            commObj.Id,
            result.Id,
            'Communication Id should match'
        );
    
        Assert.areEqual(
            expectedMcmsId,
            result.MCMSId__c,
            'MCMS Id should be populated from the response'
        );
    }
    
 /**
 * @Author:      Accenture
 * @Date:        17-11-2026
 * @Purpose:     Test method for updateCommunicationMCMSId with an invalid response.
 *               Verifies that the method handles invalid JSON without failing nd returns the Communication record with a null MCMS Id.
 */
    @isTest
    static void updateCommunicationMCMSIdInvalidResponseTest() {
        // Given        
        MCMS_Communication__c commObj = [Select id, Delivery_Status__c,MCMSId__c from MCMS_Communication__c limit 1];
        String response = 'invalid json';
    
        // When
        MCMS_Communication__c result =
            MCMS_SMS_Email_CommunicationRecord.updateCommunicationMCMSId(
                response,
                commObj.Id
            );
    
        // Then
        Assert.areEqual(
            commObj.Id,
            result.Id,
            'Communication Id should still match'
        );
    
        Assert.areEqual(
            null,
            result.MCMSId__c,
            'MCMS Id should be null when the response cannot be parsed'
        );
    }
    
}