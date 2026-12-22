/**********************************************************************************************
* @Author:      Accenture
* @Date:        19 Dec 2026
* @Description: Default field values for a new PHOCS Water Lab Test Requisition.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                19 Dec -  EHIS-6001/6295/6296 - Accenture - Initial version.
                21 Dec -  EHIS-6001/6295/6296 - Accenture - Blank record type defaults not set by the requisition defaults.
                22 Dec -  EHIS-6001/6295/6296 - Accenture - Linked intakes read from the intake account (officer field access).
***********************************************************************************************/
public with sharing class PHOCSWaterLabRequisitionDefaults implements PHOCSLabRequisitionDefaultsService.DefaultsProvider {
    public static final String CLASS_NAME = 'PHOCSWaterLabRequisitionDefaults';
    public static final String RT_WATER_LAB_TEST_REQUISITION = 'PHOCSWaterLabTestRequisition';

    public static final String FIELD_SAMPLING_SITE = 'SamplingSite__c';
    public static final String FIELD_SAMPLE_TYPE = 'SampleType__c';
    public static final String FIELD_STATUS = 'Status__c';
    public static final String FIELD_TYPE = 'Type__c';
    public static final String FIELD_BOIL_ADVISORY = 'BoilAdvisory__c';
    public static final String FIELD_SPECIMEN_SOURCE = 'SpecimenSource__c';
    public static final String FIELD_SAMPLE_REASON = 'SampleReason__c';
    public static final String FIELD_SUBMITTED_FOR_DWPA = 'SubmittedforDWPA__c';
    public static final String FIELD_TO_LABORATORY = 'ToLaboratory__c';
    public static final String FIELD_SAMPLING_CONFIGURATION = 'SamplingConfiguration__c';
    public static final String FIELD_SAMPLE_TEST_TYPE = 'TestCategory__c';

    public static final String SAMPLE_TYPE_DRINKING_WATER = 'Drinking Water';
    public static final String STATUS_DRAFT = 'Draft';
    public static final String TYPE_INTAKE_RAW = 'Intake/raw';
    public static final String BOIL_ADVISORY_YES = 'Yes';
    public static final String BOIL_ADVISORY_NO = 'No';
    public static final String SPECIMEN_SOURCE_COMBINED = 'Combined';
    public static final String SAMPLE_TEST_TYPE_BACTERIOLOGICAL = 'Bacteriological';

    public static final String CASE_RT_WATER_ADVISORIES = 'PHOCSWaterAdvisories';
    public static final String CASE_STATUS_OPEN = 'Open';
    public static final String ADVISORY_TYPE_BOIL_WATER_NOTICE = 'Boil water notice';
    public static final String ASSET_RT_DRINKING_WATER_COMPONENT = 'PHOCSDrinkingWaterSystemComponent';
    public static final String CONFIG_RT_BACTERIOLOGICAL = 'PHOCSBacteriologicalSamplingConfiguration';
    public static final String SAMPLING_REASON_MONITORING = 'Monitoring';
    public static final List<String> FIELDS_BLANK_IF_NOT_DEFAULTED = new List<String>{
        FIELD_SAMPLE_REASON, FIELD_SAMPLE_TEST_TYPE, FIELD_TO_LABORATORY
    };
    public static final Set<String> EXCLUDED_INTAKE_STATUSES = new Set<String>{ 'Inactive', 'Decommissioned' };

    public static final String MAPPING_SPECIMEN_SOURCE_BY_CATEGORY_L1 = 'SpecimenSourceByCategoryL1';
    public static final String MAPPING_TYPE_BY_COMPONENT_TYPE = 'TypeByComponentType';
    public static final String MAPPING_SAMPLE_REASON_BY_SAMPLING_REASON = 'SampleReasonBySamplingReason';

    private Map<String, String> specimenSourceByCategoryL1;
    private Map<String, String> typeByComponentType;
    private Map<String, String> sampleReasonBySamplingReason;

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Applies water defaults for DWS / Water Source Intake facilities.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public void applyDefaults(List<PHOCSLabRequisitionDefaultsService.RequisitionContext> contexts) {
        List<PHOCSLabRequisitionDefaultsService.RequisitionContext> waterContexts =
            new List<PHOCSLabRequisitionDefaultsService.RequisitionContext>();
        Set<Id> facilityIds = new Set<Id>();
        Set<Id> drinkingWaterSystemIds = new Set<Id>();
        for (PHOCSLabRequisitionDefaultsService.RequisitionContext context : contexts) {
            if (!context.isDrinkingWaterSystem() && !context.isWaterSourceIntake()) {
                continue;
            }
            waterContexts.add(context);
            facilityIds.add(context.facility.Id);
            if (context.isDrinkingWaterSystem()) {
                drinkingWaterSystemIds.add(context.facility.Id);
            }
        }
        if (waterContexts.isEmpty()) {
            return;
        }

        specimenSourceByCategoryL1 = PHOCSLabRequisitionDefaultsService.getValueMapping(
            RT_WATER_LAB_TEST_REQUISITION, MAPPING_SPECIMEN_SOURCE_BY_CATEGORY_L1);
        typeByComponentType = PHOCSLabRequisitionDefaultsService.getValueMapping(
            RT_WATER_LAB_TEST_REQUISITION, MAPPING_TYPE_BY_COMPONENT_TYPE);
        sampleReasonBySamplingReason = PHOCSLabRequisitionDefaultsService.getValueMapping(
            RT_WATER_LAB_TEST_REQUISITION, MAPPING_SAMPLE_REASON_BY_SAMPLING_REASON);

        Set<Id> facilitiesWithBoilWaterNotice = getFacilitiesWithOpenBoilWaterNotice(facilityIds);
        Map<Id, Set<String>> intakeCategoriesBySystem = getLinkedIntakeCategories(drinkingWaterSystemIds);

        for (PHOCSLabRequisitionDefaultsService.RequisitionContext context : waterContexts) {
            context.putDefault(FIELD_SAMPLE_TYPE, SAMPLE_TYPE_DRINKING_WATER);
            context.putDefault(FIELD_STATUS, STATUS_DRAFT);
            context.putDefault(FIELD_TYPE, resolveType(context));
            context.putDefault(
                FIELD_BOIL_ADVISORY,
                facilitiesWithBoilWaterNotice.contains(context.facility.Id) ? BOIL_ADVISORY_YES : BOIL_ADVISORY_NO
            );

            Set<String> intakeCategories = context.isWaterSourceIntake()
                ? new Set<String>{ context.facility.CategoryL1__c }
                : intakeCategoriesBySystem.get(context.facility.Id);
            context.putDefault(FIELD_SPECIMEN_SOURCE, resolveSpecimenSource(intakeCategories, specimenSourceByCategoryL1));

            applySampleSiteDefaults(context);
            applySamplingConfigurationDefaults(context);
            for (String fieldApiName : FIELDS_BLANK_IF_NOT_DEFAULTED) {
                context.clearIfNotDefaulted(fieldApiName);
            }
        }
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: One source type -> its value; several -> Combined; none -> null.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @TestVisible
    private static String resolveSpecimenSource(Set<String> categoryL1Values, Map<String, String> specimenSourceByCategoryL1) {
        Set<String> specimenSources = new Set<String>();
        if (categoryL1Values != null) {
            for (String categoryL1 : categoryL1Values) {
                if (categoryL1 != null && specimenSourceByCategoryL1.containsKey(categoryL1)) {
                    specimenSources.add(specimenSourceByCategoryL1.get(categoryL1));
                }
            }
        }
        if (specimenSources.isEmpty()) {
            return null;
        }
        return specimenSources.size() == 1 ? new List<String>(specimenSources)[0] : SPECIMEN_SOURCE_COMBINED;
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Intake/raw for an intake, otherwise mapped from the site component type.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private String resolveType(PHOCSLabRequisitionDefaultsService.RequisitionContext context) {
        if (context.isWaterSourceIntake()) {
            return TYPE_INTAKE_RAW;
        }
        Asset component = context.sampleSite == null ? null : context.sampleSite.DrinkingWaterComponent__r;
        if (component == null || component.RecordType == null
            || component.RecordType.DeveloperName != ASSET_RT_DRINKING_WATER_COMPONENT) {
            return null;
        }
        return typeByComponentType.get(component.Type__c);
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Sampling Site and mapped Sample Reason from the Sampling Site.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private void applySampleSiteDefaults(PHOCSLabRequisitionDefaultsService.RequisitionContext context) {
        context.putDefault(FIELD_SAMPLING_SITE, context.sampleSiteId);
        if (context.sampleSite == null || String.isBlank(context.sampleSite.SamplingReason__c)) {
            return;
        }
        context.putDefault(FIELD_SAMPLE_REASON, sampleReasonBySamplingReason.get(context.sampleSite.SamplingReason__c));
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: DWPA, plus routine monitoring values for a Bacteriological / Monitoring configuration.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static void applySamplingConfigurationDefaults(PHOCSLabRequisitionDefaultsService.RequisitionContext context) {
        SamplingConfiguration__c configuration = context.samplingConfiguration;
        if (configuration == null) {
            return;
        }
        context.putDefault(FIELD_SUBMITTED_FOR_DWPA, configuration.SubmittedforDWPA__c);

        Boolean isBacteriological = configuration.RecordType != null
            && configuration.RecordType.DeveloperName == CONFIG_RT_BACTERIOLOGICAL;
        Boolean isMonitoringSite = context.sampleSite != null
            && context.sampleSite.SamplingReason__c == SAMPLING_REASON_MONITORING;
        if (isBacteriological && isMonitoringSite) {
            context.putDefault(FIELD_TO_LABORATORY, context.facility.BacteriologicalTestingLab__c);
            context.putDefault(FIELD_SAMPLING_CONFIGURATION, configuration.Id);
            context.putDefault(FIELD_SAMPLE_TEST_TYPE, SAMPLE_TEST_TYPE_BACTERIOLOGICAL);
        }
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Facilities with an open boil water notice advisory.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Set<Id> getFacilitiesWithOpenBoilWaterNotice(Set<Id> facilityIds) {
        Set<Id> result = new Set<Id>();
        for (Case advisory : [
            SELECT AccountId
            FROM Case
            WHERE AccountId IN :facilityIds
                AND RecordType.DeveloperName = :CASE_RT_WATER_ADVISORIES
                AND Status = :CASE_STATUS_OPEN
                AND TypeOfAdvisory__c = :ADVISORY_TYPE_BOIL_WATER_NOTICE
            WITH USER_MODE
        ]) {
            result.add(advisory.AccountId);
        }
        return result;
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Category L1 of active linked intakes per Drinking Water System.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static Map<Id, Set<String>> getLinkedIntakeCategories(Set<Id> drinkingWaterSystemIds) {
        Map<Id, Set<String>> result = new Map<Id, Set<String>>();
        if (drinkingWaterSystemIds.isEmpty()) {
            return result;
        }
        for (AccountAccountRelation linkage : [
            SELECT AccountId, RelatedAccount.CategoryL1__c
            FROM AccountAccountRelation
            WHERE AccountId IN :drinkingWaterSystemIds
                AND IsActive = true
                AND RelatedAccount.RecordType.DeveloperName = :PHOCSLabRequisitionDefaultsService.RT_DRINKING_WATER_SOURCE_INTAKE
                AND RelatedAccount.Status__c NOT IN :EXCLUDED_INTAKE_STATUSES
            WITH USER_MODE
        ]) {
            if (!result.containsKey(linkage.AccountId)) {
                result.put(linkage.AccountId, new Set<String>());
            }
            result.get(linkage.AccountId).add(linkage.RelatedAccount.CategoryL1__c);
        }
        return result;
    }
}
