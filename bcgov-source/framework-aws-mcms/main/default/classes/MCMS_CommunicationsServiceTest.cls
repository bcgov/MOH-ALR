@isTest
public class MCMS_CommunicationsServiceTest {
    
    @testSetup
    static void setMCMSCommunicationData(){
        
        Date dob = Date.newInstance(1990, 12, 12);
        Account patient = TestDataFactory_PrimaryCare.createAccount('Patient', 'Test', 'CommunicationRecord', '9876543456', dob, false);
        patient.EMPI_Verified__pc = PCR_Constants.EMPI_VERIFIED_STATUS;
        insert patient;
        
        User adminUser = TestDataFactory_PrimaryCare.createUser(null, PCR_Constants.SYS_ADMIN, PCR_Constants.TESTUSER2490, false);
        adminUser.User_Provisioning_Role__c = 'test';
        insert adminUser;
        
        Account noCHSA = TestDataFactory_PrimaryCare.createPCNAccount('Community_Health_Services_Area',PCR_Constants.accountConstants.NO_CHSA,true);
        
        Case newCaseRecord = TestDataFactory_PrimaryCare.createAttchmentCase(PCR_Constants.CASE_STATUS, patient.PersonContactId, -7, false);
        insert newCaseRecord;
        
        List<Account> practitionerList = TestDataFactory_PrimaryCare.createAccounts(1,'Practitioner', 'Test', 'Practitioner', dob, false);
        practitionerList[0].MSP_Number__pc='8656';
        insert practitionerList;
        Contact contact = [Select Id from Contact where AccountId = :practitionerList[0].Id];  
        List<Account> clinicList = TestDataFactory_PrimaryCare.createAccounts(1,'Clinic', 'Test', 'Clinic', dob, false);
        HealthcarePractitionerFacility hcpf = TestDataFactory_PrimaryCare.createHCPFRecord('Provider',clinicList[0].Id,contact.Id, true);
        
        List<MCMS_Communication__c> commList = new List<MCMS_Communication__c>();
        for(Integer i=0; i<10; i++){
            List<MCMS_Communication__c> comm = TestDataFactory_PrimaryCare.createMCMSCommunication(newCaseRecord,adminUser,1);
            comm[0].Parent_Id__c = i<5 ? hcpf.Id : comm[0].Parent_Id__c;
            commList.add(comm[0]);
        }
        insert commList;
    }
    
    @isTest
    static void createRelatedTaskTest(){
        Test.startTest();
        //Given
        //List of Communication Records
        String description = '250 ok:  Message 40623421 accepted';
        List<MCMS_Communication__c> updatedCommList = new List<MCMS_Communication__c>();
        List<MCMS_Communication__c> commList = [Select Id, Delivery_Status__c From MCMS_Communication__c];
        
        //When
        //Record Status is changed to 'Delivered'
        for(MCMS_Communication__c commItem : commList){
            commItem.Delivery_Status__c = 'Delivery';
            commItem.Description__c = description;
            updatedCommList.add(commItem);
        }
        update updatedCommList;
        
        Test.stopTest();
        
        //Then
        //Records are created
        List<Task> listTask = [Select Id, Description, Status, Priority from Task];
        
        System.assertEquals(10,listTask.size(),'Expected Tasks not created');
        System.assertEquals('Delivery',listTask[0].Status,'Expected Tasks got created');
        System.assertEquals('Normal',listTask[0].Priority,'Expected Tasks got created');
        System.assertEquals(description,listTask[0].Description,'Task Description was not populated based on MCMS record.');
    }
    
    @isTest
    static void createManualTaskTest(){
        Test.startTest();
        //Given
        //List of Communication Records
        List<MCMS_Communication__c> updatedCommList = new List<MCMS_Communication__c>();
        List<MCMS_Communication__c> commList = [Select Id, Type__c, Delivery_Status__c From MCMS_Communication__c];
        
        //When
        //Record Status is changed to 'Delivered' and Type is Manual
        for(MCMS_Communication__c commItem : commList){
            commItem.Delivery_Status__c = 'Delivery';
            commItem.Type__c = PCR_Constants.MANUAL;
            updatedCommList.add(commItem);
        }
        update updatedCommList;
 
        Test.stopTest();
        
        //Then
        //Records are created
        List<Task> listTask = [Select Id, Status, Type, Priority, WhatId from Task];
        
        System.assertEquals(10,listTask.size(),'Expected Tasks not created');
        System.assertEquals('Delivery',listTask[0].Status,'Expected Tasks got created');
        System.assertEquals('Manual',listTask[0].Type,'Expected Tasks got created');
    }

    
    @isTest
    static void createRelatedTaskTestNeg(){
        Test.startTest();
        //Given
        //List of Communication Records
        List<MCMS_Communication__c> updatedCommList = new List<MCMS_Communication__c>();
        List<MCMS_Communication__c> commList = [Select Id, Delivery_Status__c From MCMS_Communication__c];
        
        //When
        //Record Status is not changed to 'Delivered'
        for(MCMS_Communication__c commItem : commList){
            commItem.Delivery_Status__c = 'Sent';
            updatedCommList.add(commItem);
        }
        update updatedCommList;
 
        Test.stopTest();
        
        //Then
        //Records are not created
        List<Task> listTask = [Select Id, Status, Priority, WhatId from Task];
        
        System.assertEquals(0, listTask.size(),'Unexpected Tasks got created');
    }
    
    /*********************************************************************************************************
    * Method Name: updateOwnerTest
    * Purpose: Used to test the update of Owner on MCMS_Communication__c records.
    * Created By: Accenture
    * Created For: Created As part of DHSOPR-13350
    * ********************************************************************************************************/
    @isTest
    static void updateOwnerTest(){
        //GIVEN
        //prepare the MCMS_Communication__c records
		Case newCaseRecord = [Select Id from Case LIMIT 1];
		User adminUser = [Select Id from User where Username=:PCR_Constants.TESTUSER2490];
        List<MCMS_Communication__c> commList = TestDataFactory_PrimaryCare.createMCMSCommunication(newCaseRecord,adminUser,10);
        for(Integer i=0;i<5;i++){
            commList[i].Program_Name__c='';
        }
        //WHEN
        //MCMS_Communication__c records are inserted
        Test.startTest();
        Database.insert(commList);
        Test.stopTest();
		List<MCMS_Communication__c> nonHcrCommunications = [SELECT Id,OwnerId FROM MCMS_Communication__c where Program_Name__c=null];
        List<MCMS_Communication__c> hcrCommunications = [SELECT Id,OwnerId FROM MCMS_Communication__c where Program_Name__c=:MCMS_SMS_Email_Constant.PROGRAMNAME];
        //THEN
      	//Owner of MCMS Communication record of Program Type other than HCR record will not be updated
        System.Assert(nonHcrCommunications[0].OwnerId == adminUser.Id,'OwnerId was not changed.');
        System.Assert(nonHcrCommunications[3].OwnerId == adminUser.Id,'OwnerId was not changed.');
        System.Assert(nonHcrCommunications[4].OwnerId == adminUser.Id,'OwnerId was not changed.');
        //Owner of MCMS Communication record of Program Type HCR record will be updated
        System.Assert(hcrCommunications[0].OwnerId != adminUser.Id,'OwnerId was not changed.');
        System.Assert(hcrCommunications[3].OwnerId != adminUser.Id,'OwnerId was not changed.');
        System.Assert(hcrCommunications[4].OwnerId != adminUser.Id,'OwnerId was not changed.');
    }
}
