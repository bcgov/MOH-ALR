/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: The purpose of this class is to create the default bacteriological Lab Test Requested records
*               (Escherichia Coli, Total Coliform) for a facility. Called from LocationTriggerHandler and AccountTrigger.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Default lab tests for DWS and Source Intake facilities.
***********************************************************************************************/
public with sharing class LabTestRequestedDefaultService {
    public static String CLASS_NAME = 'LabTestRequestedDefaultService';
    public static Id recordTypeDrinkingWaterSystem = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('DrinkingWaterSystem').getRecordTypeId();
    public static Id recordTypeDrinkingWaterSourceIntake = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('DrinkingWaterSourceIntake').getRecordTypeId();
    public static Id recordTypePHOCSSamplingSite = Schema.SObjectType.Location.getRecordTypeInfosByDeveloperName().get('PHOCSSamplingSite').getRecordTypeId();
    public static Id recordTypePHOCSBacteriologicalParameters = Schema.SObjectType.Lab_Test_Requested__c.getRecordTypeInfosByDeveloperName().get('PHOCSBacteriologicalParameters').getRecordTypeId();
    public static final String LAB_TEST_MASTER_RT = 'PHOCSLabTestMasterList';
    public static final String SITE_STATUS_ACTIVE = 'Active';
    public static final String LAB_BCCDC = 'BCCDC';
    public static final List<String> DEFAULT_TEST_NAMES = new List<String>{ 'Escherichia Coli', 'Total Coliform' };

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to pick Accounts where RegulatorySamplesPerMonth__c was populated from blank,
*               or BacteriologicalTestingLab__c was changed to BCCDC, and create their default lab tests.
*               Called from AccountTrigger after update.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void processAccountUpdates(List<Account> newList, Map<Id, Account> oldMap) {
        Set<Id> accountIds = new Set<Id>();

        for (Account acc : newList) {
            if (acc.RecordTypeId != recordTypeDrinkingWaterSystem && acc.RecordTypeId != recordTypeDrinkingWaterSourceIntake) {
                continue;
            }
            Account oldAcc = oldMap.get(acc.Id);
            Boolean samplesPopulated = acc.RegulatorySamplesPerMonth__c != null && oldAcc.RegulatorySamplesPerMonth__c == null;
            Boolean labChangedToBccdc = acc.BacteriologicalTestingLab__c == LAB_BCCDC && oldAcc.BacteriologicalTestingLab__c != LAB_BCCDC;

            if (samplesPopulated || labChangedToBccdc) {
                accountIds.add(acc.Id);
            }
        }

        if (!accountIds.isEmpty()) {
            createDefaultLabTests(accountIds);
        }
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to create the missing default lab tests for eligible facilities.
*               Eligible facility:
*               - Record type DrinkingWaterSystem or DrinkingWaterSourceIntake
*               - BacteriologicalTestingLab__c = BCCDC
*               - DrinkingWaterSystem only: RegulatorySamplesPerMonth__c not blank
*               - At least one active PHOCSSamplingSite Location with ParentAccount__c = the facility
*               A default test is created only when the facility has no PHOCSBacteriologicalParameters record for it yet.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void createDefaultLabTests(Set<Id> accountIds) {
        try {
            Set<Id> facilityRecordTypeIds = new Set<Id>{ recordTypeDrinkingWaterSystem, recordTypeDrinkingWaterSourceIntake };
            Set<Id> eligibleAccountIds = new Set<Id>();

            for (Account acc : [SELECT Id, RecordTypeId, RegulatorySamplesPerMonth__c FROM Account WHERE Id IN :accountIds AND RecordTypeId IN :facilityRecordTypeIds AND BacteriologicalTestingLab__c = :LAB_BCCDC AND Id IN (SELECT ParentAccount__c FROM Location WHERE RecordTypeId = :recordTypePHOCSSamplingSite AND SiteStatus__c = :SITE_STATUS_ACTIVE)]) {
                if (acc.RecordTypeId == recordTypeDrinkingWaterSourceIntake || acc.RegulatorySamplesPerMonth__c != null) {
                    eligibleAccountIds.add(acc.Id);
                }
            }

            if (eligibleAccountIds.isEmpty()) {
                return;
            }

            Map<String, Id> masterIdByTestName = new Map<String, Id>();
            for (LabTestMasterList__c master : [SELECT Id, Name FROM LabTestMasterList__c WHERE RecordType.DeveloperName = :LAB_TEST_MASTER_RT AND Name IN :DEFAULT_TEST_NAMES ORDER BY CreatedDate ASC]) {
                String testName = master.Name.toLowerCase();
                if (!masterIdByTestName.containsKey(testName)) {
                    masterIdByTestName.put(testName, master.Id);
                }
            }

            if (masterIdByTestName.size() < DEFAULT_TEST_NAMES.size()) {
                throw new DefaultLabTestException('Default Lab Test Master records not found: ' + String.join(DEFAULT_TEST_NAMES, ', ') + ' (record type ' + LAB_TEST_MASTER_RT + ').');
            }

            Map<Id, Set<String>> existingTestsByAccount = new Map<Id, Set<String>>();
            for (Lab_Test_Requested__c ltr : [SELECT Account__c, Lab_Test_Master_List__r.Name FROM Lab_Test_Requested__c WHERE RecordTypeId = :recordTypePHOCSBacteriologicalParameters AND Account__c IN :eligibleAccountIds AND Lab_Test_Master_List__r.Name IN :DEFAULT_TEST_NAMES]) {
                if (!existingTestsByAccount.containsKey(ltr.Account__c)) {
                    existingTestsByAccount.put(ltr.Account__c, new Set<String>());
                }
                existingTestsByAccount.get(ltr.Account__c).add(ltr.Lab_Test_Master_List__r.Name.toLowerCase());
            }

            List<Lab_Test_Requested__c> testsToInsert = new List<Lab_Test_Requested__c>();
            for (Id accountId : eligibleAccountIds) {
                Set<String> existingTests = existingTestsByAccount.containsKey(accountId) ? existingTestsByAccount.get(accountId) : new Set<String>();

                for (String testName : DEFAULT_TEST_NAMES) {
                    if (!existingTests.contains(testName.toLowerCase())) {
                        Lab_Test_Requested__c ltr = new Lab_Test_Requested__c();
                        ltr.RecordTypeId = recordTypePHOCSBacteriologicalParameters;
                        ltr.Account__c = accountId;
                        ltr.Lab_Test_Master_List__c = masterIdByTestName.get(testName.toLowerCase());
                        testsToInsert.add(ltr);
                    }
                }
            }

            if (!testsToInsert.isEmpty()) {
                Database.insert(testsToInsert, true);
            }

        } catch (Exception ex) {
            LogService.logAndPublish(CLASS_NAME, 'createDefaultLabTests', '', ex);
        }
    }

    public class DefaultLabTestException extends Exception {}
}