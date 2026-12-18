/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: Test class for LabTestRequestedTrigger and LabTestRequestedTriggerHandler.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  HealthAuthority__c population tests.
                15 Dec -  EHIS-6224         -  Accenture   -  Duplicate prevention and default test delete guard tests.
***********************************************************************************************/
@IsTest
public class LabTestRequestedTriggerHandlerTest {
    private static final String HA_FRASER = 'Fraser Health - FH';
    private static final String HA_INTERIOR = 'Interior Health - IH';
    private static final String ACCOUNT_RT_DWS = 'DrinkingWaterSystem';
    private static final String FRASER_FACILITY = 'Test DWS Fraser';
    private static final String INTERIOR_FACILITY = 'Test DWS Interior';
    private static final Id RT_ID_BACT_PARAMETERS = Schema.SObjectType.Lab_Test_Requested__c.getRecordTypeInfosByDeveloperName().get('PHOCSBacteriologicalParameters').getRecordTypeId();
    private static final Id RT_ID_BACT_TEST_REQUESTED = Schema.SObjectType.Lab_Test_Requested__c.getRecordTypeInfosByDeveloperName().get('PHOCSBacteriologicalTestRequested').getRecordTypeId();
    private static final Id RT_ID_LAB_TEST_MASTER = Schema.SObjectType.LabTestMasterList__c.getRecordTypeInfosByDeveloperName().get('PHOCSLabTestMasterList').getRecordTypeId();
    private static final String DEFAULT_TEST_NAME = 'Escherichia Coli';
    private static final String OTHER_TEST_NAME = 'Fecal Coliform';
    private static final String BULK_TEST_PREFIX = 'Bulk Test ';
    private static Id labTestMasterId;

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Two DWS facilities in different HAs, one requisition each, the default and one other Lab Test Master
*               record, and 200 Lab Test Master records for the bulk test (each bulk record needs its own test).
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @TestSetup
    static void setupData() {
        Id dwsRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(ACCOUNT_RT_DWS).getRecordTypeId();

        Account fraserFacility = new Account(Name = FRASER_FACILITY, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER);
        Account interiorFacility = new Account(Name = INTERIOR_FACILITY, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_INTERIOR);
        insert new List<Account>{ fraserFacility, interiorFacility };
        insert new List<LabTestRequisition__c>{new LabTestRequisition__c(FacilityName__c = fraserFacility.Id), new LabTestRequisition__c(FacilityName__c = interiorFacility.Id)};

        List<LabTestMasterList__c> masters = new List<LabTestMasterList__c>{ new LabTestMasterList__c(Name = DEFAULT_TEST_NAME, RecordTypeId = RT_ID_LAB_TEST_MASTER), new LabTestMasterList__c(Name = OTHER_TEST_NAME, RecordTypeId = RT_ID_LAB_TEST_MASTER) };
        for (Integer i = 0; i < 200; i++) {
            masters.add(new LabTestMasterList__c(Name = BULK_TEST_PREFIX + i, RecordTypeId = RT_ID_LAB_TEST_MASTER));
        }
        insert masters;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Insert with Account__c copies the Account's Health Authority.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void insertWithAccountSetsHealthAuthority() {
        Account fraserFacility = getAccount(FRASER_FACILITY);

        Test.startTest();
        Lab_Test_Requested__c testRequested = buildFacilityTest(fraserFacility.Id);
        insert testRequested;
        Test.stopTest();

        Assert.areEqual(HA_FRASER, getHealthAuthority(testRequested.Id), 'HA should be copied from the Account.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Insert with Lab_Test_Requisition__c copies the HA of the requisition's facility.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void insertWithRequisitionSetsHealthAuthority() {
        LabTestRequisition__c interiorRequisition = getRequisition(INTERIOR_FACILITY);

        Test.startTest();
        Lab_Test_Requested__c testRequested = buildRequisitionTest(interiorRequisition.Id);
        insert testRequested;
        Test.stopTest();

        Assert.areEqual(HA_INTERIOR, getHealthAuthority(testRequested.Id), 'HA should be copied from the requisition facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: When both lookups are set, the Account's HA wins.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void accountTakesPrecedenceOverRequisition() {
        Lab_Test_Requested__c testRequested = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        testRequested.Lab_Test_Requisition__c = getRequisition(INTERIOR_FACILITY).Id;

        Test.startTest();
        insert testRequested;
        Test.stopTest();

        Assert.areEqual(HA_FRASER, getHealthAuthority(testRequested.Id), 'Account HA should take precedence.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Changing Account__c on update re-derives the HA.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void updateAccountRederivesHealthAuthority() {
        Lab_Test_Requested__c testRequested = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        insert testRequested;

        Test.startTest();
        testRequested.Account__c = getAccount(INTERIOR_FACILITY).Id;
        update testRequested;
        Test.stopTest();

        Assert.areEqual(HA_INTERIOR, getHealthAuthority(testRequested.Id), 'HA should follow the new Account.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Changing Lab_Test_Requisition__c on update re-derives the HA.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void updateRequisitionRederivesHealthAuthority() {
        Lab_Test_Requested__c testRequested = buildRequisitionTest(getRequisition(FRASER_FACILITY).Id);
        insert testRequested;

        Test.startTest();
        testRequested.Lab_Test_Requisition__c = getRequisition(INTERIOR_FACILITY).Id;
        update testRequested;
        Test.stopTest();

        Assert.areEqual(HA_INTERIOR, getHealthAuthority(testRequested.Id), 'HA should follow the new requisition facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A direct change to HealthAuthority__c is reset to the derived value.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void manualHealthAuthorityChangeIsReset() {
        Lab_Test_Requested__c testRequested = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        insert testRequested;

        Test.startTest();
        testRequested.HealthAuthority__c = HA_INTERIOR;
        update testRequested;
        Test.stopTest();

        Assert.areEqual(HA_FRASER, getHealthAuthority(testRequested.Id), 'Manual HA change should be reset to the Account HA.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Clearing the lookup clears the HA. Calls the handler method directly because validation rules may require the lookup per record type.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void noParentClearsHealthAuthority() {
        Lab_Test_Requested__c testRequested = new Lab_Test_Requested__c(HealthAuthority__c = HA_FRASER);

        Test.startTest();
        LabTestRequestedTriggerHandler.populateHealthAuthority(new List<Lab_Test_Requested__c>{ testRequested });
        Test.stopTest();

        Assert.isNull(testRequested.HealthAuthority__c, 'HA should be blank when there is no parent.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: 200 mixed records in one insert: correct HA on each, and the trigger uses a fixed number of queries.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void bulkInsertSetsHealthAuthority() {
        Id fraserAccountId = getAccount(FRASER_FACILITY).Id;
        Id interiorRequisitionId = getRequisition(INTERIOR_FACILITY).Id;
        String bulkPrefix = BULK_TEST_PREFIX + '%';
        List<LabTestMasterList__c> bulkMasters = [SELECT Id FROM LabTestMasterList__c WHERE Name LIKE :bulkPrefix];
        List<Lab_Test_Requested__c> testsRequested = new List<Lab_Test_Requested__c>();

        for (Integer i = 0; i < 200; i++) {
            Lab_Test_Requested__c ltr = Math.mod(i, 2) == 0 ? buildFacilityTest(fraserAccountId) : buildRequisitionTest(interiorRequisitionId);
            ltr.Lab_Test_Master_List__c = bulkMasters[i].Id;
            testsRequested.add(ltr);
        }

        Test.startTest();
        insert testsRequested;
        Integer queriesUsed = Limits.getQueries();
        Test.stopTest();

        Assert.isTrue(queriesUsed <= 3, 'Trigger should use a fixed number of queries (HA: 2, duplicate check: 1), not one per record.');
        for (Lab_Test_Requested__c saved : [SELECT Id, Account__c, HealthAuthority__c FROM Lab_Test_Requested__c WHERE Id IN :testsRequested]) {
            String expected = saved.Account__c != null ? HA_FRASER : HA_INTERIOR;
            Assert.areEqual(expected, saved.HealthAuthority__c, 'Each record should get the HA of its parent.');
        }
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The same test cannot be added twice to the same facility.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void duplicateFacilityTestIsBlocked() {
        Id fraserAccountId = getAccount(FRASER_FACILITY).Id;
        insert buildFacilityTest(fraserAccountId);

        Test.startTest();
        Database.SaveResult result = Database.insert(buildFacilityTest(fraserAccountId), false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Duplicate facility test should be blocked.');
        Assert.areEqual(LabTestRequestedTriggerHandler.ERROR_DUPLICATE_TEST, result.getErrors()[0].getMessage(), 'Duplicate error message expected.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The same test cannot be added twice to the same requisition.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void duplicateRequisitionTestIsBlocked() {
        Id requisitionId = getRequisition(FRASER_FACILITY).Id;
        insert buildRequisitionTest(requisitionId);

        Test.startTest();
        Database.SaveResult result = Database.insert(buildRequisitionTest(requisitionId), false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Duplicate requisition test should be blocked.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Two identical records in the same insert: the first saves, the second is blocked.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void duplicateInSameTransactionIsBlocked() {
        Id fraserAccountId = getAccount(FRASER_FACILITY).Id;

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(new List<Lab_Test_Requested__c>{ buildFacilityTest(fraserAccountId), buildFacilityTest(fraserAccountId) }, false);
        Test.stopTest();

        Assert.isTrue(results[0].isSuccess(), 'First record should save.');
        Assert.isFalse(results[1].isSuccess(), 'Second identical record should be blocked.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The same test is allowed on a different facility, and changing a record to an existing test is blocked.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void sameTestOtherFacilityAllowedAndUpdateToDuplicateBlocked() {
        Id fraserAccountId = getAccount(FRASER_FACILITY).Id;
        insert buildFacilityTest(fraserAccountId);
        Lab_Test_Requested__c otherTest = buildFacilityTest(fraserAccountId);
        otherTest.Lab_Test_Master_List__c = getMasterId(OTHER_TEST_NAME);
        insert otherTest;

        Test.startTest();
        Database.SaveResult otherFacility = Database.insert(buildFacilityTest(getAccount(INTERIOR_FACILITY).Id), false);
        otherTest.Lab_Test_Master_List__c = getTestId();
        Database.SaveResult updateToDuplicate = Database.update(otherTest, false);
        Test.stopTest();

        Assert.isTrue(otherFacility.isSuccess(), 'Same test on another facility should be allowed.');
        Assert.isFalse(updateToDuplicate.isSuccess(), 'Changing a test to one the facility already has should be blocked.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A non-admin cannot delete a default test (Escherichia Coli).
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void defaultTestDeleteBlockedForNonAdmin() {
        Lab_Test_Requested__c defaultTest = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        insert defaultTest;
        LabTestRequestedTriggerHandler.isSystemAdminOverride = false;

        Test.startTest();
        Database.DeleteResult result = Database.delete(defaultTest, false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Default test delete should be blocked for non-admins.');
        Assert.areEqual(LabTestRequestedTriggerHandler.ERROR_DELETE_DEFAULT_TEST, result.getErrors()[0].getMessage(), 'Delete error message expected.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A System Administrator can delete a default test.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void defaultTestDeleteAllowedForAdmin() {
        Lab_Test_Requested__c defaultTest = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        insert defaultTest;
        LabTestRequestedTriggerHandler.isSystemAdminOverride = true;

        Test.startTest();
        Database.DeleteResult result = Database.delete(defaultTest, false);
        Test.stopTest();

        Assert.isTrue(result.isSuccess(), 'System Administrator should be able to delete a default test.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A non-admin can delete a test that is not a default test.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void nonDefaultTestDeleteAllowed() {
        Lab_Test_Requested__c otherTest = buildFacilityTest(getAccount(FRASER_FACILITY).Id);
        otherTest.Lab_Test_Master_List__c = getMasterId(OTHER_TEST_NAME);
        insert otherTest;
        LabTestRequestedTriggerHandler.isSystemAdminOverride = false;

        Test.startTest();
        Database.DeleteResult result = Database.delete(otherTest, false);
        Test.stopTest();

        Assert.isTrue(result.isSuccess(), 'Non-default tests can be deleted.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Builds a PHOCS Bacteriological Parameters record for a facility. Not inserted.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Lab_Test_Requested__c buildFacilityTest(Id accountId) {
        return new Lab_Test_Requested__c(RecordTypeId = RT_ID_BACT_PARAMETERS, Account__c = accountId, Lab_Test_Master_List__c = getTestId());
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Builds a PHOCS Bacteriological Test Requested record for a requisition. Not inserted.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Lab_Test_Requested__c buildRequisitionTest(Id requisitionId) {
        return new Lab_Test_Requested__c(RecordTypeId = RT_ID_BACT_TEST_REQUESTED, Lab_Test_Requisition__c = requisitionId, Lab_Test_Master_List__c = getTestId());
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns the default Lab Test Master Id (Escherichia Coli). Queried once per test and reused, so builders called in a loop add no queries.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Id getTestId() {
        if (labTestMasterId == null) {
            labTestMasterId = getMasterId(DEFAULT_TEST_NAME);
        }
        return labTestMasterId;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns a Lab Test Master Id by name.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Id getMasterId(String testName) {
        return [SELECT Id FROM LabTestMasterList__c WHERE Name = :testName LIMIT 1].Id;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns the test facility by name.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Account getAccount(String name) {
        return [SELECT Id FROM Account WHERE Name = :name LIMIT 1];
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns the test requisition for a facility name.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static LabTestRequisition__c getRequisition(String facilityName) {
        return [SELECT Id FROM LabTestRequisition__c WHERE FacilityName__r.Name = :facilityName LIMIT 1];
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns the saved HealthAuthority__c for a Lab Test Requested record.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static String getHealthAuthority(Id recordId) {
        return [SELECT HealthAuthority__c FROM Lab_Test_Requested__c WHERE Id = :recordId].HealthAuthority__c;
    }
}