/**********************************************************************************************
* @Author:      Accenture
* @Date:        19 Dec 2026
* @Description: Test class for the New Lab Requisition action.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                19 Dec -  EHIS-6001/6295/6296 - Accenture - Initial version.
***********************************************************************************************/
@isTest
private class PHOCSLabRequisitionDefaultsServiceTest {

    private static final String DWS_NAME = 'Test DWS';
    private static final String INTAKE_NAME = 'Test Source Intake';
    private static final String FOOD_FACILITY_NAME = 'Test Food Facility';
    private static final String DWS_SITE_NAME = 'Test DWS Monitoring Site';
    private static final String INTAKE_SITE_NAME = 'Test Intake Resample Site';
    private static final String HA_FRASER = 'Fraser Health - FH';
    private static final String LAB_CARO = 'CARO';
    private static final String RT_FOOD_LAB_TEST_REQUISITION = 'PHOCSFoodLabTestRequisition';
    private static final String CRE_PERMISSION_SET = 'EHISPHOCSCRELabTestRequisitions';
    private static final String OFFICER_ALIAS = 'nlrofcr';

    @testSetup
    private static void createTestData() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            User officer = buildUser(OFFICER_ALIAS);
            insert officer;
            PermissionSet permissionSet = [SELECT Id FROM PermissionSet WHERE Name = :CRE_PERMISSION_SET LIMIT 1];
            insert new PermissionSetAssignment(AssigneeId = officer.Id, PermissionSetId = permissionSet.Id);
        }

        Id dwsRecordTypeId = getRecordTypeId(Account.SObjectType, PHOCSLabRequisitionDefaultsService.RT_DRINKING_WATER_SYSTEM);
        Id intakeRecordTypeId = getRecordTypeId(Account.SObjectType, PHOCSLabRequisitionDefaultsService.RT_DRINKING_WATER_SOURCE_INTAKE);
        Id facilityRecordTypeId = getRecordTypeId(Account.SObjectType, 'Facility');

        Account dws = new Account(Name = DWS_NAME, RecordTypeId = dwsRecordTypeId, Type = 'Drinking Water',
            HealthAuthority__c = HA_FRASER, BacteriologicalTestingLab__c = LAB_CARO);
        Account intake = new Account(Name = INTAKE_NAME, RecordTypeId = intakeRecordTypeId,
            HealthAuthority__c = HA_FRASER, CategoryL1__c = 'Surface Water');
        Account foodFacility = new Account(Name = FOOD_FACILITY_NAME, RecordTypeId = facilityRecordTypeId);
        insert new List<Account>{ dws, intake, foodFacility };

        Asset storageComponent = new Asset(Name = 'Test Storage Tank', AccountId = dws.Id, Type__c = 'Storage',
            RecordTypeId = getRecordTypeId(Asset.SObjectType, PHOCSWaterLabRequisitionDefaults.ASSET_RT_DRINKING_WATER_COMPONENT));
        insert storageComponent;

        Id samplingSiteRecordTypeId = getRecordTypeId(Schema.Location.SObjectType, 'PHOCSSamplingSite');
        Schema.Location dwsSite = new Schema.Location(Name = DWS_SITE_NAME, RecordTypeId = samplingSiteRecordTypeId,
            ParentAccount__c = dws.Id, SiteStatus__c = 'Active', SamplingReason__c = 'Monitoring',
            DrinkingWaterComponent__c = storageComponent.Id);
        Schema.Location intakeSite = new Schema.Location(Name = INTAKE_SITE_NAME, RecordTypeId = samplingSiteRecordTypeId,
            ParentAccount__c = intake.Id, SiteStatus__c = 'Active', SamplingReason__c = 'Resample');
        insert new List<Schema.Location>{ dwsSite, intakeSite };

        insert new List<SamplingConfiguration__c>{
            new SamplingConfiguration__c(SampleSite__c = dwsSite.Id, Status__c = 'Active',
                SampleAnalysisType__c = 'Bacteriological', SubmittedforDWPA__c = 'Yes',
                RecordTypeId = getRecordTypeId(SamplingConfiguration__c.SObjectType, PHOCSWaterLabRequisitionDefaults.CONFIG_RT_BACTERIOLOGICAL)),
            new SamplingConfiguration__c(SampleSite__c = dwsSite.Id, Status__c = 'Active',
                SampleAnalysisType__c = 'Chemical/Physical', SubmittedforDWPA__c = 'No',
                RecordTypeId = getRecordTypeId(SamplingConfiguration__c.SObjectType, 'PHOCSChemicalSamplingConfiguration'))
        };

        Id advisoryRecordTypeId = getRecordTypeId(Case.SObjectType, PHOCSWaterLabRequisitionDefaults.CASE_RT_WATER_ADVISORIES);
        insert new List<Case>{
            new Case(AccountId = dws.Id, RecordTypeId = advisoryRecordTypeId, Status = 'Open', Origin = 'Web',
                Type = 'Drinking Water', TypeOfAdvisory__c = PHOCSWaterLabRequisitionDefaults.ADVISORY_TYPE_BOIL_WATER_NOTICE),
            new Case(AccountId = intake.Id, RecordTypeId = advisoryRecordTypeId, Status = 'Open', Origin = 'Web',
                Type = 'Drinking Water', TypeOfAdvisory__c = 'Water quality advisory')
        };
    }

    @isTest
    private static void returnsRecordTypesGrantedToUser() {
        User officer = [SELECT Id FROM User WHERE Alias = :OFFICER_ALIAS AND IsActive = true LIMIT 1];
        Id waterRecordTypeId = getRecordTypeId(LabTestRequisition__c.SObjectType, PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION);

        PHOCSNewLabRequisitionController.RecordTypeResult result;
        System.runAs(officer) {
            Test.startTest();
            List<PHOCSNewLabRequisitionController.RecordTypeResult> results = PHOCSNewLabRequisitionController.getAvailableRecordTypes();
            Test.stopTest();
            System.assertEquals(1, results.size(), 'The action must always return exactly one result');
            result = results[0];
        }

        Set<Id> returnedIds = new Set<Id>();
        for (RecordType recordType : result.recordTypes) {
            returnedIds.add(recordType.Id);
        }
        System.assert(returnedIds.contains(waterRecordTypeId), 'Water Lab Test Requisition record type must be available');
        System.assert(!returnedIds.contains(getMasterRecordTypeId()), 'Master record type must never be returned');
        System.assertEquals(result.recordTypes.size(), result.recordTypeCount, 'Count must match the list size');
        System.assert(returnedIds.contains(result.defaultRecordTypeId), 'Default record type must be one of the returned record types');
        for (RecordType recordType : result.recordTypes) {
            System.assert(result.recordTypeDescriptions.contains('|' + recordType.Id + '=') && result.recordTypeDescriptions.contains('|' + recordType.Name + '='), 'Each returned record type must have a description entry');
        }
    }

    @isTest
    private static void returnsOnlyRecordTypesAvailableToRunningUser() {
        User userWithoutPermissionSet = buildUser('nlrnone');
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert userWithoutPermissionSet;
        }

        System.runAs(userWithoutPermissionSet) {
            Test.startTest();
            PHOCSNewLabRequisitionController.RecordTypeResult result = PHOCSNewLabRequisitionController.getAvailableRecordTypes()[0];
            Test.stopTest();

            Map<Id, Schema.RecordTypeInfo> infos = Schema.SObjectType.LabTestRequisition__c.getRecordTypeInfosById();
            for (RecordType recordType : result.recordTypes) {
                System.assert(infos.get(recordType.Id).isAvailable(), 'Only available record types may be returned');
                System.assert(!infos.get(recordType.Id).isMaster(), 'Master record type must never be returned');
            }
            System.assertEquals(result.recordTypes.size(), result.recordTypeCount, 'Count must match the list size');
            if (result.recordTypes.isEmpty()) {
                System.assertEquals(null, result.defaultRecordTypeId, 'No default when no record type is available');
            }
        }
    }

    @isTest
    private static void drinkingWaterSystemAccountGetsWaterDefaults() {
        Account dws = getAccount(DWS_NAME);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, dws.Id, null, null);

        System.assertEquals(String.valueOf(dws.Id), defaults.get(PHOCSLabRequisitionDefaultsService.FIELD_FACILITY_NAME), 'Facility Name');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.SAMPLE_TYPE_DRINKING_WATER, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLE_TYPE), 'Sample Type');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.STATUS_DRAFT, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_STATUS), 'Status');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.BOIL_ADVISORY_YES, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_BOIL_ADVISORY), 'Open boil water notice');
        System.assert(!defaults.containsKey(PHOCSWaterLabRequisitionDefaults.FIELD_TYPE), 'Type stays blank for a DWS without component');
        System.assert(!defaults.containsKey(PHOCSWaterLabRequisitionDefaults.FIELD_SPECIMEN_SOURCE), 'Specimen Source blank without linked intakes');
        System.assert(!defaults.containsKey(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_SITE), 'No Sampling Site from an account');
        for (String fieldApiName : PHOCSWaterLabRequisitionDefaults.FIELDS_BLANK_IF_NOT_DEFAULTED) {
            System.assertEquals('', defaults.get(fieldApiName), fieldApiName + ' is sent blank to clear the record type default');
        }
    }

    @isTest
    private static void waterSourceIntakeAccountGetsIntakeDefaults() {
        Account intake = getAccount(INTAKE_NAME);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, intake.Id, null, null);

        System.assertEquals(PHOCSWaterLabRequisitionDefaults.TYPE_INTAKE_RAW, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_TYPE), 'Type');
        System.assertEquals('Surface', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SPECIMEN_SOURCE), 'Specimen Source');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.BOIL_ADVISORY_NO, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_BOIL_ADVISORY), 'No boil water notice');
    }

    @isTest
    private static void drinkingWaterSystemSampleSiteGetsSiteDefaults() {
        Account dws = getAccount(DWS_NAME);
        Schema.Location site = getSite(DWS_SITE_NAME);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, dws.Id, site.Id, null);

        System.assertEquals(String.valueOf(site.Id), defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_SITE), 'Sampling Site');
        System.assertEquals('Monitoring', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLE_REASON), 'Sample Reason');
        System.assertEquals('Storage system', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_TYPE), 'Type from component');
        System.assert(!defaults.containsKey(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_CONFIGURATION), 'No configuration from a site');
    }

    @isTest
    private static void intakeSampleSiteMapsResample() {
        Account intake = getAccount(INTAKE_NAME);
        Schema.Location site = getSite(INTAKE_SITE_NAME);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, intake.Id, site.Id, null);

        System.assertEquals('Monitoring Resample', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLE_REASON), 'Sample Reason');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.TYPE_INTAKE_RAW, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_TYPE), 'Type');
    }

    @isTest
    private static void bacteriologicalConfigurationGetsRoutineMonitoringDefaults() {
        Account dws = getAccount(DWS_NAME);
        Schema.Location site = getSite(DWS_SITE_NAME);
        SamplingConfiguration__c configuration = getConfiguration(PHOCSWaterLabRequisitionDefaults.CONFIG_RT_BACTERIOLOGICAL);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, dws.Id, site.Id, configuration.Id);

        System.assertEquals(configuration.SubmittedforDWPA__c, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SUBMITTED_FOR_DWPA), 'Submitted for DWPA copied from the configuration');
        System.assertEquals(LAB_CARO, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_TO_LABORATORY), 'To Laboratory from facility');
        System.assertEquals(String.valueOf(configuration.Id), defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_CONFIGURATION), 'Sampling Configuration');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.SAMPLE_TEST_TYPE_BACTERIOLOGICAL, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLE_TEST_TYPE), 'Sample Test Type');
        System.assertEquals(String.valueOf(site.Id), defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_SITE), 'Sampling Site');
    }

    @isTest
    private static void otherConfigurationCopiesDwpaOnly() {
        Account dws = getAccount(DWS_NAME);
        Schema.Location site = getSite(DWS_SITE_NAME);
        SamplingConfiguration__c configuration = getConfiguration('PHOCSChemicalSamplingConfiguration');

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, dws.Id, site.Id, configuration.Id);

        System.assertEquals(configuration.SubmittedforDWPA__c, defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SUBMITTED_FOR_DWPA), 'Submitted for DWPA copied from the configuration');
        System.assertEquals('', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_TO_LABORATORY), 'No routine To Laboratory');
        System.assertEquals('', defaults.get(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLE_TEST_TYPE), 'No routine Sample Test Type');
        System.assert(!defaults.containsKey(PHOCSWaterLabRequisitionDefaults.FIELD_SAMPLING_CONFIGURATION), 'No routine configuration');
    }

    @isTest
    private static void otherRecordTypeGetsCommonDefaultsOnly() {
        Account dws = getAccount(DWS_NAME);
        Schema.Location site = getSite(DWS_SITE_NAME);

        Map<String, Object> defaults = getDefaults(RT_FOOD_LAB_TEST_REQUISITION, dws.Id, site.Id, null);

        System.assertEquals(
            new Set<String>{ PHOCSLabRequisitionDefaultsService.FIELD_FACILITY_NAME },
            defaults.keySet(), 'Only Facility Name');
    }

    @isTest
    private static void nonWaterFacilityGetsCommonDefaultsOnly() {
        Account foodFacility = getAccount(FOOD_FACILITY_NAME);

        Map<String, Object> defaults = getDefaults(PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, foodFacility.Id, null, null);

        System.assertEquals(new Set<String>{ PHOCSLabRequisitionDefaultsService.FIELD_FACILITY_NAME }, defaults.keySet(), 'Only Facility Name');
    }

    @isTest
    private static void resolveSpecimenSourceMatrix() {
        Map<String, String> l1Mapping = new Map<String, String>{ 'Surface Water' => 'Surface', 'Groundwater' => 'Groundwater', 'Bulkwater' => 'Other' };
        System.assertEquals('Surface', PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Surface Water' }, l1Mapping), 'Surface Water');
        System.assertEquals('Groundwater', PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Groundwater' }, l1Mapping), 'Groundwater');
        System.assertEquals('Other', PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Bulkwater' }, l1Mapping), 'Bulkwater');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.SPECIMEN_SOURCE_COMBINED,
            PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Surface Water', 'Groundwater' }, l1Mapping), 'Different source types');
        System.assertEquals(PHOCSWaterLabRequisitionDefaults.SPECIMEN_SOURCE_COMBINED,
            PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Groundwater', 'Bulkwater', null }, l1Mapping), 'Different source types, blank ignored');
        System.assertEquals(null, PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>(), l1Mapping), 'No intakes');
        System.assertEquals(null, PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(null, l1Mapping), 'No intakes');
        System.assertEquals(null, PHOCSWaterLabRequisitionDefaults.resolveSpecimenSource(new Set<String>{ 'Community Water System' }, l1Mapping), 'Unmapped L1');
    }

    @isTest
    private static void deployedMappingsUseValidPicklistValues() {
        Map<String, Schema.SObjectField> sourceFieldByType = new Map<String, Schema.SObjectField>{
            PHOCSWaterLabRequisitionDefaults.MAPPING_SPECIMEN_SOURCE_BY_CATEGORY_L1 => Account.CategoryL1__c,
            PHOCSWaterLabRequisitionDefaults.MAPPING_TYPE_BY_COMPONENT_TYPE => Asset.Type__c,
            PHOCSWaterLabRequisitionDefaults.MAPPING_SAMPLE_REASON_BY_SAMPLING_REASON => Schema.Location.SamplingReason__c
        };
        Map<String, Schema.SObjectField> targetFieldByType = new Map<String, Schema.SObjectField>{
            PHOCSWaterLabRequisitionDefaults.MAPPING_SPECIMEN_SOURCE_BY_CATEGORY_L1 => LabTestRequisition__c.SpecimenSource__c,
            PHOCSWaterLabRequisitionDefaults.MAPPING_TYPE_BY_COMPONENT_TYPE => LabTestRequisition__c.Type__c,
            PHOCSWaterLabRequisitionDefaults.MAPPING_SAMPLE_REASON_BY_SAMPLING_REASON => LabTestRequisition__c.SampleReason__c
        };

        Integer checked = 0;
        for (String mappingType : targetFieldByType.keySet()) {
            Map<String, String> mapping = PHOCSLabRequisitionDefaultsService.getValueMapping(
                PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION, mappingType);
            Set<String> sourceValues = getPicklistValues(sourceFieldByType.get(mappingType));
            Set<String> targetValues = getPicklistValues(targetFieldByType.get(mappingType));
            for (String source : mapping.keySet()) {
                System.assert(sourceValues.contains(source), mappingType + ': unknown source value ' + source);
                System.assert(targetValues.contains(mapping.get(source)), mappingType + ': unknown target value ' + mapping.get(source));
                checked++;
            }
        }
        System.assert(checked > 0, 'Water mapping records must be deployed');
    }

    private static Set<String> getPicklistValues(Schema.SObjectField field) {
        Set<String> values = new Set<String>();
        for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
            values.add(entry.getValue());
        }
        return values;
    }

    @isTest
    private static void missingRecordTypeReturnsCommonDefaults() {
        Account dws = getAccount(DWS_NAME);
        PHOCSLabRequisitionDefaultsController.Request request = new PHOCSLabRequisitionDefaultsController.Request();
        request.facilityId = dws.Id;

        Test.startTest();
        List<PHOCSLabRequisitionDefaultsController.Result> results =
            PHOCSLabRequisitionDefaultsController.getDefaultFieldValues(new List<PHOCSLabRequisitionDefaultsController.Request>{ request });
        Test.stopTest();

        Map<String, Object> defaults = (Map<String, Object>) JSON.deserializeUntyped(results[0].defaultFieldValues);
        System.assertEquals(new Set<String>{ PHOCSLabRequisitionDefaultsService.FIELD_FACILITY_NAME }, defaults.keySet(), 'Only Facility Name');
    }

    private static Map<String, Object> getDefaults(String recordTypeDeveloperName, Id facilityId, Id sampleSiteId, Id configurationId) {
        useTestMappings();
        PHOCSLabRequisitionDefaultsController.Request request = new PHOCSLabRequisitionDefaultsController.Request();
        request.recordTypeId = getRecordTypeId(LabTestRequisition__c.SObjectType, recordTypeDeveloperName);
        request.facilityId = facilityId;
        request.sampleSiteId = sampleSiteId;
        request.samplingConfigurationId = configurationId;

        Test.startTest();
        List<PHOCSLabRequisitionDefaultsController.Result> results =
            PHOCSLabRequisitionDefaultsController.getDefaultFieldValues(new List<PHOCSLabRequisitionDefaultsController.Request>{ request });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'One result per request');
        return (Map<String, Object>) JSON.deserializeUntyped(results[0].defaultFieldValues);
    }

    private static void useTestMappings() {
        List<Map<String, String>> rows = new List<Map<String, String>>();
        String water = PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION;
        Map<String, Map<String, String>> targetBySourceByType = new Map<String, Map<String, String>>{
            PHOCSWaterLabRequisitionDefaults.MAPPING_SPECIMEN_SOURCE_BY_CATEGORY_L1 => new Map<String, String>{
                'Surface Water' => 'Surface', 'Groundwater' => 'Groundwater', 'Bulkwater' => 'Other' },
            PHOCSWaterLabRequisitionDefaults.MAPPING_TYPE_BY_COMPONENT_TYPE => new Map<String, String>{
                'Storage' => 'Storage system', 'Treatment' => 'Treatment system', 'Distribution' => 'Distribution system' },
            PHOCSWaterLabRequisitionDefaults.MAPPING_SAMPLE_REASON_BY_SAMPLING_REASON => new Map<String, String>{
                'Monitoring' => 'Monitoring', 'Resample' => 'Monitoring Resample' }
        };
        for (String mappingType : targetBySourceByType.keySet()) {
            Map<String, String> targetBySource = targetBySourceByType.get(mappingType);
            for (String source : targetBySource.keySet()) {
                rows.add(new Map<String, String>{
                    'LabTestRequisitionRecordType__c' => water, 'MappingType__c' => mappingType,
                    'SourceValue__c' => source, 'TargetValue__c' => targetBySource.get(source) });
            }
        }
        PHOCSLabRequisitionDefaultsService.valueMappings = (List<PHOCSLabRequisitionDefaultMapping__mdt>)
            JSON.deserialize(JSON.serialize(rows), List<PHOCSLabRequisitionDefaultMapping__mdt>.class);
    }

    private static Id getMasterRecordTypeId() {
        for (Schema.RecordTypeInfo info : Schema.SObjectType.LabTestRequisition__c.getRecordTypeInfos()) {
            if (info.isMaster()) {
                return info.getRecordTypeId();
            }
        }
        return null;
    }

    private static User buildUser(String alias) {
        Profile minimumAccessProfile = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        String unique = alias + String.valueOf(System.currentTimeMillis());
        return new User(
            Alias = alias,
            Email = unique + '@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'NewLabRequisitionTest',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = minimumAccessProfile.Id,
            TimeZoneSidKey = 'America/Vancouver',
            Username = unique + '@test.com.phocs'
        );
    }

    private static Id getRecordTypeId(Schema.SObjectType sObjectType, String developerName) {
        return sObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get(developerName).getRecordTypeId();
    }

    private static Account getAccount(String name) {
        return [SELECT Id FROM Account WHERE Name = :name LIMIT 1];
    }

    private static Schema.Location getSite(String name) {
        return [SELECT Id FROM Location WHERE Name = :name LIMIT 1];
    }

    private static SamplingConfiguration__c getConfiguration(String recordTypeDeveloperName) {
        // SubmittedforDWPA__c is set on save by the Populate_Set_Submitted_for_DWPA flow, so read the saved value
        return [SELECT Id, SubmittedforDWPA__c FROM SamplingConfiguration__c WHERE RecordType.DeveloperName = :recordTypeDeveloperName LIMIT 1];
    }
}
