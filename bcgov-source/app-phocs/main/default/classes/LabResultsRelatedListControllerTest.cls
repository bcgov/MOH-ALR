/**********************************************************************************************
* @Author:      Accenture
* @Date:        21 Dec 2026
* @Description: The purpose of this class is to cover code coverage of LabResultsRelatedListController.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
*               21 Dec -  PHOCS-XXX  -  Deepak  -  Initial test class.
***********************************************************************************************/
@isTest
public class LabResultsRelatedListControllerTest {
    private static final String CASE_WITH_RESULTS = 'Case With Lab Results';
    private static final String CASE_WITHOUT_REQUISITION = 'Case Without Requisition';
    private static final String CASE_WITHOUT_TESTS = 'Case Without Lab Tests';
    private static final String OTHER_CASE = 'Other Case';

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Creates four Cases: one with two requisitions that hold lab tests, one with no requisition,
*               one with a requisition that has no lab tests, and another Case whose lab test must never be returned.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @testSetup
    static void setupData() {

        // Get Account Record Type
        Id accountRecordTypeId =
        Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName()
        .get('Facility')
        .getRecordTypeId();

        // Get Case Record Type
        Id caseRecordTypeId =
        Schema.SObjectType.Case
        .getRecordTypeInfosByDeveloperName()
        .get('PHOCSComplaint')
        .getRecordTypeId();

        // Get Requisition Record Type
        Id requisitionRecordTypeId =
        Schema.SObjectType.LabTestRequisition__c
        .getRecordTypeInfosByDeveloperName()
        .get('PHOCSWaterLabTestRequisition')
        .getRecordTypeId();

        // Create Account
        Account acc = new Account(
        Name = 'Test Facility',
        RecordTypeId = accountRecordTypeId
);
insert acc;

        List<Case> cases = new List<Case>{
            new Case(
        Subject = CASE_WITH_RESULTS,
        AccountId = acc.Id,
        RecordTypeId = caseRecordTypeId
    ),
           new Case(
        Subject = CASE_WITHOUT_REQUISITION,
        AccountId = acc.Id,
        RecordTypeId = caseRecordTypeId
    ),
           new Case(
        Subject = CASE_WITHOUT_TESTS,
        AccountId = acc.Id,
        RecordTypeId = caseRecordTypeId
    ),
           new Case(
        Subject = OTHER_CASE,
        AccountId = acc.Id,
        RecordTypeId = caseRecordTypeId
    )
        };
        insert cases;

        Id caseWithResultsId = getCaseId(CASE_WITH_RESULTS);
        Id caseWithoutTestsId = getCaseId(CASE_WITHOUT_TESTS);
        Id otherCaseId = getCaseId(OTHER_CASE);

        List<LabTestRequisition__c> requisitions =
        new List<LabTestRequisition__c>{
        new LabTestRequisition__c(
            Case__c = caseWithResultsId,
            RecordTypeId = requisitionRecordTypeId,
            FacilityName__c = acc.Id
        ),
        new LabTestRequisition__c(
            Case__c = caseWithResultsId,
            RecordTypeId = requisitionRecordTypeId,
            FacilityName__c = acc.Id
        ),
        new LabTestRequisition__c(
            Case__c = caseWithoutTestsId,
            RecordTypeId = requisitionRecordTypeId,
            FacilityName__c = acc.Id
        ),
        new LabTestRequisition__c(
            Case__c = otherCaseId,
            RecordTypeId = requisitionRecordTypeId,
            FacilityName__c = acc.Id
        )
    };
insert requisitions;

        // Two requisitions of the same Case, so results from both must be returned together.
        List<LabTestRequisition__c> caseRequisitions = [SELECT Id FROM LabTestRequisition__c WHERE Case__c = :caseWithResultsId ORDER BY CreatedDate, Id];
        Id otherRequisitionId = [SELECT Id FROM LabTestRequisition__c WHERE Case__c = :otherCaseId LIMIT 1].Id;

        List<LabTestRequired__c> labTests = new List<LabTestRequired__c>{
            new LabTestRequired__c(LabTestRequisition__c = caseRequisitions[0].Id, ResultValue__c = 'A', FlagResult__c = 'H', Comments__c = 'Newest', TestDate__c = System.now().addDays(-1)),
            new LabTestRequired__c(LabTestRequisition__c = caseRequisitions[0].Id, ResultValue__c = 'B', FlagResult__c = 'L', Comments__c = 'Oldest', TestDate__c = System.now().addDays(-3)),
            new LabTestRequired__c(LabTestRequisition__c = caseRequisitions[1].Id, ResultValue__c = 'C', FlagResult__c = 'N', Comments__c = 'Middle', TestDate__c = System.now().addDays(-2)),
            new LabTestRequired__c(LabTestRequisition__c = otherRequisitionId, ResultValue__c = 'X', FlagResult__c = 'N', Comments__c = 'Belongs to another Case', TestDate__c = System.now())
        };
        insert labTests;
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies lab tests of all the requisitions of the Case are returned, newest Test Date first,
*               and that the lab test of another Case is not returned.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_ReturnsTestsOfAllCaseRequisitions() {
        Test.startTest();
        List<LabResultsRelatedListController.LabResultRow> rows = LabResultsRelatedListController.getLabResults(getCaseId(CASE_WITH_RESULTS));
        Test.stopTest();

        Assert.areEqual(3, rows.size(), 'The three lab tests of the two requisitions of the Case should be returned.');
        Assert.areEqual('A', rows[0].resultValue, 'The most recent Test Date should come first.');
        Assert.areEqual('C', rows[1].resultValue, 'The middle Test Date should come second.');
        Assert.areEqual('B', rows[2].resultValue, 'The oldest Test Date should come last.');
        for (LabResultsRelatedListController.LabResultRow row : rows) {
            Assert.areNotEqual('X', row.resultValue, 'A lab test that belongs to another Case should not be returned.');
        }
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies the row carries the record Id, Name and the mapped field values.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_MapsFieldsToRow() {
        LabTestRequired__c expected = [SELECT Id, Name FROM LabTestRequired__c WHERE ResultValue__c = 'A' LIMIT 1];

        Test.startTest();
        List<LabResultsRelatedListController.LabResultRow> rows = LabResultsRelatedListController.getLabResults(getCaseId(CASE_WITH_RESULTS));
        Test.stopTest();

        Assert.areEqual(expected.Id, rows[0].id, 'The row Id should be the Lab Test Required Id.');
        Assert.areEqual(expected.Name, rows[0].name, 'The row name should be the Lab Test Required Name.');
        Assert.areEqual('H', rows[0].flagResult, 'Flag Result should be mapped to the row.');
        Assert.isNotNull(rows[0].testDate, 'Test Date should be mapped to the row.');
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies an empty list is returned when the Case has no Lab Test Requisition.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_CaseWithoutRequisition_ReturnsEmptyList() {
        Test.startTest();
        List<LabResultsRelatedListController.LabResultRow> rows = LabResultsRelatedListController.getLabResults(getCaseId(CASE_WITHOUT_REQUISITION));
        Test.stopTest();

        Assert.areEqual(0, rows.size(), 'No rows should be returned when the Case has no Lab Test Requisition.');
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies an empty list is returned when the Case has a requisition without any lab test.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_RequisitionWithoutTests_ReturnsEmptyList() {
        Test.startTest();
        List<LabResultsRelatedListController.LabResultRow> rows = LabResultsRelatedListController.getLabResults(getCaseId(CASE_WITHOUT_TESTS));
        Test.stopTest();

        Assert.areEqual(0, rows.size(), 'No rows should be returned when the requisition of the Case has no lab tests.');
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies an AuraHandledException is thrown when the Case Id is null.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_NullCaseId_ThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            LabResultsRelatedListController.getLabResults(null);
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        Assert.isTrue(exceptionThrown, 'An AuraHandledException should be thrown when the Case Id is null.');
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Verifies an unexpected error is logged and surfaced as an AuraHandledException.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @isTest
    public static void testGetLabResults_UnexpectedError_ThrowsAuraHandledException() {
        Boolean exceptionThrown = false;
        LabResultsRelatedListController.throwTestException = true;

        Test.startTest();
        try {
            LabResultsRelatedListController.getLabResults(getCaseId(CASE_WITH_RESULTS));
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        Assert.isTrue(exceptionThrown, 'An unexpected error should be surfaced as an AuraHandledException.');
    }

    private static Id getCaseId(String subject) {
        return [SELECT Id FROM Case WHERE Subject = :subject LIMIT 1].Id;
    }
}