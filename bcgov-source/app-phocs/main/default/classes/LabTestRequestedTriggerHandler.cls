/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: The purpose of this class is to create methods which can be used by different trigger events
*               on Lab_Test_Requested__c.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Populate HealthAuthority__c from Account or Lab Test Requisition.
                15 Dec -  EHIS-6224         -  Accenture   -  Prevent duplicate tests; only System Administrators can delete default tests.
***********************************************************************************************/
public with sharing class LabTestRequestedTriggerHandler {
    public static String CLASS_NAME = 'LabTestRequestedTriggerHandler';
    public static Id recordTypePHOCSBacteriologicalParameters = Schema.SObjectType.Lab_Test_Requested__c.getRecordTypeInfosByDeveloperName().get('PHOCSBacteriologicalParameters').getRecordTypeId();
    public static Id recordTypePHOCSBacteriologicalTestRequested = Schema.SObjectType.Lab_Test_Requested__c.getRecordTypeInfosByDeveloperName().get('PHOCSBacteriologicalTestRequested').getRecordTypeId();
    public static final String PROFILE_SYSTEM_ADMIN = 'System Administrator';
    public static final String ERROR_DUPLICATE_TEST = 'This test has already been added. Select a different test.';
    public static final String ERROR_DELETE_DEFAULT_TEST = 'Default bacteriological tests cannot be deleted. Contact your System Administrator.';
    @TestVisible
    private static Boolean isSystemAdminOverride;

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to call all before insert submethods.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void beforeInsert(List<Lab_Test_Requested__c> newList) {
        populateHealthAuthority(newList);
        preventDuplicateTests(newList, null);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to call all before update submethods. Only records where the
*               Account or Lab Test Requisition changed, the Health Authority was changed directly, or the
*               Health Authority is blank are passed to populateHealthAuthority.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void beforeUpdate(List<Lab_Test_Requested__c> newList, Map<Id, Lab_Test_Requested__c> oldMap) {
        List<Lab_Test_Requested__c> filteredList = new List<Lab_Test_Requested__c>();

        for (Lab_Test_Requested__c ltr : newList) {
            Lab_Test_Requested__c oldLtr = oldMap.get(ltr.Id);
            if (ltr.Account__c != oldLtr.Account__c || ltr.Lab_Test_Requisition__c != oldLtr.Lab_Test_Requisition__c || ltr.HealthAuthority__c != oldLtr.HealthAuthority__c || String.isBlank(ltr.HealthAuthority__c)) {
                filteredList.add(ltr);
            }
        }

        if (!filteredList.isEmpty()) {
            populateHealthAuthority(filteredList);
        }
        preventDuplicateTests(newList, oldMap);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to call all before delete submethods.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void beforeDelete(List<Lab_Test_Requested__c> oldList) {
        preventDefaultTestDeletion(oldList);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to populate HealthAuthority__c on Lab Test Requested records.
*               Account__c populated: copy Account HealthAuthority__c.
*               Lab_Test_Requisition__c populated: copy the Requisition's FacilityName__r.HealthAuthority__c.
*               Account takes precedence; the Requisition is used when the Account gives no value.
*               Set to null when neither parent gives a value.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @TestVisible
    private static void populateHealthAuthority(List<Lab_Test_Requested__c> newList) {
        try {
            Set<Id> accountIds = new Set<Id>();
            Set<Id> requisitionIds = new Set<Id>();

            for (Lab_Test_Requested__c ltr : newList) {
                if (ltr.Account__c != null) {
                    accountIds.add(ltr.Account__c);
                }
                if (ltr.Lab_Test_Requisition__c != null) {
                    requisitionIds.add(ltr.Lab_Test_Requisition__c);
                }
            }

            Map<Id, Account> accountMap = new Map<Id, Account>();
            if (!accountIds.isEmpty()) {
                accountMap = new Map<Id, Account>([SELECT Id, HealthAuthority__c FROM Account WHERE Id IN :accountIds]);
            }

            Map<Id, LabTestRequisition__c> requisitionMap = new Map<Id, LabTestRequisition__c>();
            if (!requisitionIds.isEmpty()) {
                requisitionMap = new Map<Id, LabTestRequisition__c>([SELECT Id, FacilityName__r.HealthAuthority__c FROM LabTestRequisition__c WHERE Id IN :requisitionIds]);
            }

            for (Lab_Test_Requested__c ltr : newList) {
                String healthAuthority = accountMap.get(ltr.Account__c)?.HealthAuthority__c;

                if (String.isBlank(healthAuthority)) {
                    healthAuthority = requisitionMap.get(ltr.Lab_Test_Requisition__c)?.FacilityName__r?.HealthAuthority__c;
                }

                ltr.HealthAuthority__c = healthAuthority;
            }

        } catch (Exception ex) {
            LogService.logAndPublish(CLASS_NAME, 'populateHealthAuthority', '', ex);
        }
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to stop the same test being added twice to the same parent.
*               PHOCSBacteriologicalParameters: unique per Account__c + Lab_Test_Master_List__c.
*               PHOCSBacteriologicalTestRequested: unique per Lab_Test_Requisition__c + Lab_Test_Master_List__c.
*               Checks existing records and other records in the same transaction. On update, only records whose
*               record type, parent or test changed are checked. No try/catch: on an error the save is blocked
*               rather than letting a duplicate through.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static void preventDuplicateTests(List<Lab_Test_Requested__c> newList, Map<Id, Lab_Test_Requested__c> oldMap) {
        List<Lab_Test_Requested__c> filteredList = new List<Lab_Test_Requested__c>();
        Set<Id> parentIds = new Set<Id>();
        Set<Id> testIds = new Set<Id>();

        for (Lab_Test_Requested__c ltr : newList) {
            Id parentId = getParentId(ltr);
            if (parentId == null || ltr.Lab_Test_Master_List__c == null) {
                continue;
            }

            Lab_Test_Requested__c oldLtr = oldMap?.get(ltr.Id);
            if (oldLtr != null && oldLtr.RecordTypeId == ltr.RecordTypeId && getParentId(oldLtr) == parentId && oldLtr.Lab_Test_Master_List__c == ltr.Lab_Test_Master_List__c) {
                continue;
            }

            filteredList.add(ltr);
            parentIds.add(parentId);
            testIds.add(ltr.Lab_Test_Master_List__c);
        }

        if (filteredList.isEmpty()) {
            return;
        }

        Set<Id> recordTypeIds = new Set<Id>{ recordTypePHOCSBacteriologicalParameters, recordTypePHOCSBacteriologicalTestRequested };
        Map<String, Id> existingIdByKey = new Map<String, Id>();
        for (Lab_Test_Requested__c existing : [SELECT Id, RecordTypeId, Account__c, Lab_Test_Requisition__c, Lab_Test_Master_List__c FROM Lab_Test_Requested__c WHERE RecordTypeId IN :recordTypeIds AND Lab_Test_Master_List__c IN :testIds AND (Account__c IN :parentIds OR Lab_Test_Requisition__c IN :parentIds)]) {
            existingIdByKey.put(buildKey(existing), existing.Id);
        }

        Set<String> keysInTransaction = new Set<String>();
        for (Lab_Test_Requested__c ltr : filteredList) {
            String key = buildKey(ltr);
            Id existingId = existingIdByKey.get(key);

            if ((existingId != null && existingId != ltr.Id) || keysInTransaction.contains(key)) {
                ltr.addError(ERROR_DUPLICATE_TEST);
            } else {
                keysInTransaction.add(key);
            }
        }
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to stop anyone except System Administrators deleting the default
*               PHOCSBacteriologicalParameters tests (LabTestRequestedDefaultService.DEFAULT_TEST_NAMES).
*               Tests added by users can still be deleted. No try/catch: on an error the delete is blocked.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static void preventDefaultTestDeletion(List<Lab_Test_Requested__c> oldList) {
        List<Lab_Test_Requested__c> filteredList = new List<Lab_Test_Requested__c>();
        Set<Id> testIds = new Set<Id>();

        for (Lab_Test_Requested__c ltr : oldList) {
            if (ltr.RecordTypeId == recordTypePHOCSBacteriologicalParameters && ltr.Lab_Test_Master_List__c != null) {
                filteredList.add(ltr);
                testIds.add(ltr.Lab_Test_Master_List__c);
            }
        }

        if (filteredList.isEmpty() || isSystemAdmin()) {
            return;
        }

        Set<String> defaultTestNames = new Set<String>();
        for (String testName : LabTestRequestedDefaultService.DEFAULT_TEST_NAMES) {
            defaultTestNames.add(testName.toLowerCase());
        }

        Map<Id, LabTestMasterList__c> masterMap = new Map<Id, LabTestMasterList__c>([SELECT Id, Name FROM LabTestMasterList__c WHERE Id IN :testIds]);

        for (Lab_Test_Requested__c ltr : filteredList) {
            String testName = masterMap.get(ltr.Lab_Test_Master_List__c)?.Name;
            if (testName != null && defaultTestNames.contains(testName.toLowerCase())) {
                ltr.addError(ERROR_DELETE_DEFAULT_TEST);
            }
        }
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to return the parent Id that makes a test unique for its record type.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Id getParentId(Lab_Test_Requested__c ltr) {
        if (ltr.RecordTypeId == recordTypePHOCSBacteriologicalParameters) {
            return ltr.Account__c;
        }
        if (ltr.RecordTypeId == recordTypePHOCSBacteriologicalTestRequested) {
            return ltr.Lab_Test_Requisition__c;
        }
        return null;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to build the duplicate key: record type + parent + test.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static String buildKey(Lab_Test_Requested__c ltr) {
        return ltr.RecordTypeId + '-' + getParentId(ltr) + '-' + ltr.Lab_Test_Master_List__c;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to check whether the running user has the System Administrator profile.
*               Tests can set isSystemAdminOverride to cover both paths.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Boolean isSystemAdmin() {
        if (isSystemAdminOverride != null) {
            return isSystemAdminOverride;
        }
        return [SELECT Name FROM Profile WHERE Id = :UserInfo.getProfileId()].Name == PROFILE_SYSTEM_ADMIN;
    }
}