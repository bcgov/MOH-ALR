/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: Test class for LabTestRequestedDefaultService, LocationTriggerHandler and the
*               AccountTrigger call to LabTestRequestedDefaultService.processAccountUpdates.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Default lab test creation tests.
***********************************************************************************************/
@IsTest
public class LabTestRequestedDefaultServiceTest {
    private static final String HA_FRASER = 'Fraser Health - FH';
    private static final String DWS_READY = 'Test DWS Ready';
    private static final String SOURCE_INTAKE_READY = 'Test Source Intake Ready';
    private static final String DWS_NO_LAB = 'Test DWS No Lab';
    private static final String DWS_NO_SAMPLES = 'Test DWS No Samples';
    private static final String SITE_STATUS_INACTIVE = 'Temporarily inactive';
    private static final Id RT_ID_LAB_TEST_MASTER = Schema.SObjectType.LabTestMasterList__c.getRecordTypeInfosByDeveloperName().get('PHOCSLabTestMasterList').getRecordTypeId();

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Four facilities covering the eligibility rules, and the two default Lab Test Master records.
*               No sampling sites yet, so no default tests are created during setup.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @TestSetup
    static void setupData() {
        Id dwsRecordTypeId = LabTestRequestedDefaultService.recordTypeDrinkingWaterSystem;
        Id sourceIntakeRecordTypeId = LabTestRequestedDefaultService.recordTypeDrinkingWaterSourceIntake;

        insert new List<Account>{
            new Account(Name = DWS_READY, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER, PopulationServedper24hrs__c = 4000, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC),
            new Account(Name = SOURCE_INTAKE_READY, RecordTypeId = sourceIntakeRecordTypeId, HealthAuthority__c = HA_FRASER, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC),
            new Account(Name = DWS_NO_LAB, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER, PopulationServedper24hrs__c = 4000),
            new Account(Name = DWS_NO_SAMPLES, RecordTypeId = dwsRecordTypeId, HealthAuthority__c = HA_FRASER, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC)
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
* @description: An active sampling site on an eligible DWS creates Escherichia Coli and Total Coliform.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void activeSiteOnDwsCreatesDefaultTests() {
        Id accountId = getAccountId(DWS_READY);

        Test.startTest();
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Both default tests should be created.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: An active sampling site on a Source Intake with BCCDC creates the defaults (no samples per month needed).
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void activeSiteOnSourceIntakeCreatesDefaultTests() {
        Id accountId = getAccountId(SOURCE_INTAKE_READY);

        Test.startTest();
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Both default tests should be created for a Source Intake.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: An inactive site creates nothing; changing it to Active creates the defaults.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void siteChangedToActiveCreatesDefaultTests() {
        Id accountId = getAccountId(DWS_READY);
        Schema.Location site = buildSite(accountId, SITE_STATUS_INACTIVE);
        insert site;
        Assert.areEqual(0, countDefaultTests(accountId), 'Inactive site should not create defaults.');

        Test.startTest();
        site.SiteStatus__c = LabTestRequestedDefaultService.SITE_STATUS_ACTIVE;
        update site;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should be created when the site becomes active.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A second active site on the same facility does not create the defaults again.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void secondActiveSiteDoesNotDuplicate() {
        Id accountId = getAccountId(DWS_READY);
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);

        Test.startTest();
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should exist only once per facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A DWS with an active site but no lab gets defaults once BacteriologicalTestingLab__c is set to BCCDC.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void labChangedToBccdcCreatesDefaultTests() {
        Id accountId = getAccountId(DWS_NO_LAB);
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Assert.areEqual(0, countDefaultTests(accountId), 'No lab: no defaults.');

        Test.startTest();
        update new Account(Id = accountId, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should be created when the lab changes to BCCDC.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: A DWS with an active site and BCCDC gets defaults once RegulatorySamplesPerMonth__c is populated from blank.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void samplesPopulatedCreatesDefaultTests() {
        Id accountId = getAccountId(DWS_NO_SAMPLES);
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Assert.areEqual(0, countDefaultTests(accountId), 'No samples per month on a DWS: no defaults.');

        Test.startTest();
        update new Account(Id = accountId, PopulationServedper24hrs__c = 4000);
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should be created when samples per month is populated.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: An eligible facility with no active sampling site gets no defaults when its fields change.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void noActiveSiteCreatesNothing() {
        Id accountId = getAccountId(DWS_NO_LAB);

        Test.startTest();
        update new Account(Id = accountId, BacteriologicalTestingLab__c = LabTestRequestedDefaultService.LAB_BCCDC);
        Test.stopTest();

        Assert.areEqual(0, countDefaultTests(accountId), 'No active sampling site: no defaults.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: If the default Lab Test Master records are missing, nothing is created and the error is logged, not thrown.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void missingMasterRecordsCreatesNothing() {
        Id accountId = getAccountId(DWS_READY);
        delete [SELECT Id FROM LabTestMasterList__c];

        Test.startTest();
        insert buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE);
        Test.stopTest();

        Assert.areEqual(0, countDefaultTests(accountId), 'No master records: no defaults, and the site still saves.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: 200 active sites for one facility in one insert create the defaults once.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @IsTest
    static void bulkSitesCreateDefaultsOnce() {
        Id accountId = getAccountId(DWS_READY);
        List<Schema.Location> sites = new List<Schema.Location>();
        for (Integer i = 0; i < 200; i++) {
            sites.add(buildSite(accountId, LabTestRequestedDefaultService.SITE_STATUS_ACTIVE));
        }

        Test.startTest();
        insert sites;
        Test.stopTest();

        Assert.areEqual(2, countDefaultTests(accountId), 'Defaults should be created once for the facility.');
    }

/**
* @author: Deepak
* @date: 15 Dec 2026
* @description: Builds a PHOCS Sampling Site for a facility. Not inserted.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Schema.Location buildSite(Id accountId, String status) {
        return new Schema.Location(Name = 'Test Sampling Site', RecordTypeId = LabTestRequestedDefaultService.recordTypePHOCSSamplingSite, ParentAccount__c = accountId, SiteStatus__c = status);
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