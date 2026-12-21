/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: Test class for LocationTrigger (after insert, after update) and LocationTriggerHandler.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Default lab tests when a PHOCS Sampling Site becomes active.
***********************************************************************************************/
@IsTest
public class LocationTriggerHandlerTest {
    private static final String HA_FRASER = 'Fraser Health - FH';
    private static final String FACILITY_ONE = 'Test DWS One';
    private static final String FACILITY_TWO = 'Test DWS Two';
    private static final String SITE_STATUS_INACTIVE = 'Temporarily inactive';
    private static final Id RT_ID_LAB_TEST_MASTER = Schema.SObjectType.LabTestMasterList__c.getRecordTypeInfosByDeveloperName().get('PHOCSLabTestMasterList').getRecordTypeId();

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Two eligible DWS facilities (BCCDC lab, samples per month populated) and the two default Lab Test Master records.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @TestSetup
    static void setupData() {
        Id dwsRecordTypeId = LabTestRequestedDefaultService.recordTypeDrinkingWaterSystem;

        insert new List<Account>{
            new Account(Name = FACILITY_ONE, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER, PopulationServedper24hrs__c = 4000, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC),
            new Account(Name = FACILITY_TWO, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER, PopulationServedper24hrs__c = 4000, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC)
        };

        List<LabTestMasterList__c> masters = new List<LabTestMasterList__c>();
        for (String testName : LabTestRequestedDefaultService.DEFAULT_TEST_NAMES) {
            masters.add(new LabTestMasterList__c(Name = testName, RecordTypeId = RT_ID_LAB_TEST_MASTER));
        }
        insert masters;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After insert: an Active sampling site creates the default tests on its facility.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void activeSiteInsertCreatesDefaultTests() {
        Id accountId = getAccountId(FACILITY_ONE);

        Test.startTest();
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Both default tests should be created.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After insert: an inactive sampling site creates nothing.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void inactiveSiteInsertCreatesNothing() {
        Id accountId = getAccountId(FACILITY_ONE);

        Test.startTest();
        insert buildSite(accountId, SITE_STATUS_INACTIVE);
        Test.stopTest();

        Assert.areEqual(0, countDefaultTests(accountId), 'Inactive site should not create defaults.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After insert: a sampling site with no ParentAccount__c is skipped and still saves.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void siteWithoutFacilityIsSkipped() {
        Schema.Location site = buildSite(null, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);

        Test.startTest();
        insert site;
        Test.stopTest();

        Assert.isNotNull(site.Id, 'Site without a facility should still save.');
        Assert.areEqual(0, [SELECT COUNT() FROM Lab_Test_Requested__c], 'No tests should be created without a facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After update: changing SiteStatus__c to Active creates the default tests.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void siteChangedToActiveCreatesDefaultTests() {
        Id accountId = getAccountId(FACILITY_ONE);
        Schema.Location site = buildSite(accountId, SITE_STATUS_INACTIVE);
        insert site;

        Test.startTest();
        site.SiteStatus__c = LabTestRequestedDefaultService.SITE_STATUS_ACTIVE;
        update site;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should be created when the site becomes active.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After update: moving an Active site to another facility creates the defaults on the new facility.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void activeSiteMovedToAnotherFacilityCreatesDefaultTests() {
        Id facilityTwoId = getAccountId(FACILITY_TWO);
        Schema.Location site = buildSite(getAccountId(FACILITY_ONE), LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        insert site;

        Test.startTest();
        site.ParentAccount__c = facilityTwoId;
        update site;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(facilityTwoId), 'Defaults should be created on the new facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: After update: other changes to an already Active site do not create the defaults again.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void otherUpdateOnActiveSiteDoesNotDuplicate() {
        Id accountId = getAccountId(FACILITY_ONE);
        Schema.Location site = buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        insert site;

        Test.startTest();
        site.Name = 'Renamed Sampling Site';
        update site;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should still exist only once.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: 200 Active sites across two facilities in one insert create the defaults once per facility.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void bulkInsertCreatesDefaultsOncePerFacility() {
        Id facilityOneId = getAccountId(FACILITY_ONE);
        Id facilityTwoId = getAccountId(FACILITY_TWO);
        List<Schema.Location> sites = new List<Schema.Location>();
        for (Integer i = 0; i < 200; i++) {
            sites.add(buildSite(Math.mod(i, 2) == 0 ? facilityOneId : facilityTwoId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE));
        }

        Test.startTest();
        insert sites;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(facilityOneId), 'Facility one should have the defaults once.');
        Assert.areEqual(2, countDefaultTests(facilityTwoId), 'Facility two should have the defaults once.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Builds a PHOCS Sampling Site for a facility. Not inserted.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Schema.Location buildSite(Id accountId, String siteStatus) {
        return new Schema.Location(Name = 'Test Sampling Site', RecordTypeId = LabTestRequestedDefaultService.recordTypePHOCSSamplingSite, ParentAccount__c = accountId, SiteStatus__c = siteStatus);
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Returns a test facility Id by name.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Id getAccountId(String name) {
        return [SELECT Id FROM Account WHERE Name = :name LIMIT 1].Id;
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Counts the facility's PHOCS Bacteriological Parameters records for the default tests.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Integer countDefaultTests(Id accountId) {
        return [SELECT COUNT() FROM Lab_Test_Requested__c WHERE Account__c = :accountId AND RecordTypeId = :LabTestRequestedDefaultService.recordTypePHOCSBacteriologicalParameters AND Lab_Test_Master_List__r.Name IN :LabTestRequestedDefaultService.DEFAULT_TEST_NAMES];
    }
}