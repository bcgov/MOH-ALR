/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: The purpose of this class is to create methods which can be used by different trigger events on Location.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Create default lab tests when a PHOCS Sampling Site becomes active.
***********************************************************************************************/
public with sharing class LocationTriggerHandler {
    public static String CLASS_NAME = 'LocationTriggerHandler';

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to call all after insert submethods.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void afterInsert(List<Schema.Location> newList) {
        createDefaultLabTests(newList, null);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to call all after update submethods.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static void afterUpdate(List<Schema.Location> newList, Map<Id, Schema.Location> oldMap) {
        createDefaultLabTests(newList, oldMap);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: The purpose of this method is to collect the facilities of PHOCS Sampling Sites that were created as Active,
*               changed to Active, or moved to another facility while Active, and pass them to LabTestRequestedDefaultService.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static void createDefaultLabTests(List<Schema.Location> newList, Map<Id, Schema.Location> oldMap) {
        Set<Id> accountIds = new Set<Id>();

        for (Schema.Location loc : newList) {
            if (loc.RecordTypeId != LabTestRequestedDefaultService.recordTypePHOCSSamplingSite || loc.ParentAccount__c == null || loc.SiteStatus__c != LabTestRequestedDefaultService.SITE_STATUS_ACTIVE) {
                continue;
            }

            Schema.Location oldLoc = oldMap?.get(loc.Id);
            Boolean becameActive = oldLoc == null || oldLoc.SiteStatus__c != LabTestRequestedDefaultService.SITE_STATUS_ACTIVE || oldLoc.RecordTypeId != loc.RecordTypeId;
            Boolean parentChanged = oldLoc != null && oldLoc.ParentAccount__c != loc.ParentAccount__c;

            if (becameActive || parentChanged) {
                accountIds.add(loc.ParentAccount__c);
            }
        }

        if (!accountIds.isEmpty()) {
            LabTestRequestedDefaultService.createDefaultLabTests(accountIds);
        }
    }
}