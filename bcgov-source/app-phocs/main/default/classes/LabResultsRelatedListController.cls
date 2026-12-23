/**********************************************************************************************
* @Author:      Accenture
* @Date:        21 Dec 2026
* @Description: The purpose of this class is to serve the Lab Results related list LWC placed on the
*               Case record page. For the Case it finds the Lab Test Requisitions (LabTestRequisition__c.Case__c),
*               then returns the Lab Tests Required (LabTestRequired__c) that belong to those requisitions.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
*               21 Dec -  PHOCS-6183bbbbbb  -  Deepak      -  Initial version.
***********************************************************************************************/
public with sharing class LabResultsRelatedListController {
    private static final String CLASS_NAME = 'LabResultsRelatedListController';
    // Safety cap so a Case with an unusually large number of results cannot overload the page.
    private static final Integer MAX_ROWS = 2000;

    @TestVisible
    private static Boolean throwTestException = false;

    public class LabResultRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String testName;
        @AuraEnabled public String method;
        @AuraEnabled public String status;
        @AuraEnabled public String resultValue;
        @AuraEnabled public String flagResult;
        @AuraEnabled public String unitOfMeasure;
        @AuraEnabled public String physicalQuantity;
        @AuraEnabled public Datetime testDate;
        @AuraEnabled public Datetime reportedOn;
    }

/**
* @author: Deepak
* @date: 21 Dec 2026
* @description: Returns the Lab Tests Required for every Lab Test Requisition linked to the Case, newest
*               Test Date first. Step 1 collects the requisition Ids of the Case; step 2 queries the
*               Lab Tests Required of those requisitions. Unit of Measure shows the picklist value recorded on the
*               result (Unit_of_Measure__c) and falls back to the formula value (UnitOfMeasure__c) when it is blank.
* @param caseId The Case record Id the component is placed on.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @AuraEnabled
    public static List<LabResultRow> getLabResults(Id caseId) {
        try {
            if (Test.isRunningTest() && throwTestException) {
                throw new IllegalArgumentException('Test Exception');
            }
            if (caseId == null) {
                throw new AuraHandledException('A Case Id is required to load the lab results.');
            }

            List<LabResultRow> rows = new List<LabResultRow>();

            Map<Id, LabTestRequisition__c> requisitionsById = new Map<Id, LabTestRequisition__c>([SELECT Id FROM LabTestRequisition__c WHERE Case__c = :caseId]);
            if (requisitionsById.isEmpty()) {
                return rows;
            }
            Set<Id> requisitionIds = requisitionsById.keySet();

            for (LabTestRequired__c labTest : [SELECT Id, Name, Test__r.Name, Method__c, Status__c, ResultValue__c, FlagResult__c, UnitOfMeasure__c, Unit_of_Measure__c, PhysicalQuantity__c, TestDate__c, ReportedOn__c
                                               FROM LabTestRequired__c
                                               WHERE LabTestRequisition__c IN :requisitionIds ORDER BY TestDate__c DESC NULLS LAST, Name LIMIT :MAX_ROWS]) {
                LabResultRow row = new LabResultRow();
                row.id = labTest.Id;
                row.name = labTest.Name;
                row.testName = labTest.Test__r?.Name;
                row.method = labTest.Method__c;
                row.status = labTest.Status__c;
                row.resultValue = labTest.ResultValue__c;
                row.flagResult = labTest.FlagResult__c;
                row.unitOfMeasure = String.isNotBlank(labTest.Unit_of_Measure__c) ? labTest.Unit_of_Measure__c : labTest.UnitOfMeasure__c;
                row.physicalQuantity = labTest.PhysicalQuantity__c;
                row.testDate = labTest.TestDate__c;
                row.reportedOn = labTest.ReportedOn__c;
                rows.add(row);
            }
            return rows;
        } catch (AuraHandledException ex) {
            throw ex;
        } catch (Exception ex) {
            LogService.logAndPublish(CLASS_NAME, 'getLabResults', String.valueOf(caseId), ex);
            throw new AuraHandledException(ex.getMessage());
        }
    }
}