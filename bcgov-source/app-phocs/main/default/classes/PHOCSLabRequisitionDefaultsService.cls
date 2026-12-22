/**********************************************************************************************
* @Author:      Accenture
* @Date:        19 Dec 2026
* @Description: Builds default field values for a new Lab Test Requisition; record-type logic via DefaultsProvider.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                19 Dec -  EHIS-6001/6295/6296 - Accenture - Initial version.
                21 Dec -  EHIS-6001/6295/6296 - Accenture - Added clearIfNotDefaulted.
***********************************************************************************************/
public with sharing class PHOCSLabRequisitionDefaultsService {
    public static final String CLASS_NAME = 'PHOCSLabRequisitionDefaultsService';

    public static final String FIELD_FACILITY_NAME = 'FacilityName__c';

    public static final String RT_DRINKING_WATER_SYSTEM = 'DrinkingWaterSystem';
    public static final String RT_DRINKING_WATER_SOURCE_INTAKE = 'DrinkingWaterSourceIntake';

    @TestVisible
    private static final Map<String, Type> PROVIDER_BY_RECORD_TYPE = new Map<String, Type>{
        PHOCSWaterLabRequisitionDefaults.RT_WATER_LAB_TEST_REQUISITION => PHOCSWaterLabRequisitionDefaults.class
    };

    public interface DefaultsProvider {
        void applyDefaults(List<RequisitionContext> contexts);
    }

    @TestVisible
    private static List<PHOCSLabRequisitionDefaultMapping__mdt> valueMappings {
        get {
            if (valueMappings == null) {
                valueMappings = PHOCSLabRequisitionDefaultMapping__mdt.getAll().values();
            }
            return valueMappings;
        }
        set;
    }

    public class RequisitionContext {
        public Id recordTypeId { get; private set; }
        public String recordTypeDeveloperName { get; private set; }
        public Id facilityId { get; private set; }
        public Id sampleSiteId { get; private set; }
        public Id samplingConfigurationId { get; private set; }

        public Account facility { get; set; }
        public Schema.Location sampleSite { get; set; }
        public SamplingConfiguration__c samplingConfiguration { get; set; }

        public Map<String, Object> defaultFieldValues { get; private set; }

        public RequisitionContext(Id recordTypeId, Id facilityId, Id sampleSiteId, Id samplingConfigurationId) {
            this.recordTypeId = recordTypeId;
            this.facilityId = facilityId;
            this.sampleSiteId = sampleSiteId;
            this.samplingConfigurationId = samplingConfigurationId;
            this.defaultFieldValues = new Map<String, Object>();
            Schema.RecordTypeInfo recordTypeInfo = recordTypeId == null
                ? null
                : Schema.SObjectType.LabTestRequisition__c.getRecordTypeInfosById().get(recordTypeId);
            this.recordTypeDeveloperName = recordTypeInfo == null ? null : recordTypeInfo.getDeveloperName();
        }

        public String getFacilityRecordType() {
            return facility == null || facility.RecordType == null ? null : facility.RecordType.DeveloperName;
        }

        public Boolean isDrinkingWaterSystem() {
            return getFacilityRecordType() == RT_DRINKING_WATER_SYSTEM;
        }

        public Boolean isWaterSourceIntake() {
            return getFacilityRecordType() == RT_DRINKING_WATER_SOURCE_INTAKE;
        }

        public void putDefault(String fieldApiName, Object value) {
            if (value != null && String.isNotBlank(String.valueOf(value))) {
                defaultFieldValues.put(fieldApiName, value);
            }
        }

        public void clearIfNotDefaulted(String fieldApiName) {
            if (!defaultFieldValues.containsKey(fieldApiName)) {
                defaultFieldValues.put(fieldApiName, '');
            }
        }

        public String toJson() {
            return JSON.serialize(defaultFieldValues);
        }
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Populates default field values; errors are logged, never thrown.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static List<RequisitionContext> buildDefaultFieldValues(List<RequisitionContext> contexts) {
        for (RequisitionContext context : contexts) {
            context.putDefault(FIELD_FACILITY_NAME, context.facilityId);
        }

        try {
            loadSourceRecords(contexts);
        } catch (Exception ex) {
            LogService.logAndPublish(CLASS_NAME, 'buildDefaultFieldValues', '', ex);
            return contexts;
        }

        Map<String, List<RequisitionContext>> contextsByRecordType = new Map<String, List<RequisitionContext>>();
        for (RequisitionContext context : contexts) {
            if (!PROVIDER_BY_RECORD_TYPE.containsKey(context.recordTypeDeveloperName)) {
                continue;
            }
            if (!contextsByRecordType.containsKey(context.recordTypeDeveloperName)) {
                contextsByRecordType.put(context.recordTypeDeveloperName, new List<RequisitionContext>());
            }
            contextsByRecordType.get(context.recordTypeDeveloperName).add(context);
        }

        for (String recordTypeDeveloperName : contextsByRecordType.keySet()) {
            try {
                DefaultsProvider provider =
                    (DefaultsProvider) PROVIDER_BY_RECORD_TYPE.get(recordTypeDeveloperName).newInstance();
                provider.applyDefaults(contextsByRecordType.get(recordTypeDeveloperName));
            } catch (Exception ex) {
                LogService.logAndPublish(CLASS_NAME, 'buildDefaultFieldValues', recordTypeDeveloperName, ex);
            }
        }
        return contexts;
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Source -> target value map from PHOCSLabRequisitionDefaultMapping__mdt.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    public static Map<String, String> getValueMapping(String recordTypeDeveloperName, String mappingType) {
        Map<String, String> targetBySource = new Map<String, String>();
        for (PHOCSLabRequisitionDefaultMapping__mdt mapping : valueMappings) {
            if (mapping.LabTestRequisitionRecordType__c == recordTypeDeveloperName
                && mapping.MappingType__c == mappingType
                && String.isNotBlank(mapping.SourceValue__c)) {
                targetBySource.put(mapping.SourceValue__c, mapping.TargetValue__c);
            }
        }
        return targetBySource;
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Loads source records in user mode.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    private static void loadSourceRecords(List<RequisitionContext> contexts) {
        Set<Id> facilityIds = new Set<Id>();
        Set<Id> sampleSiteIds = new Set<Id>();
        Set<Id> samplingConfigurationIds = new Set<Id>();
        for (RequisitionContext context : contexts) {
            if (context.facilityId != null) {
                facilityIds.add(context.facilityId);
            }
            if (context.sampleSiteId != null) {
                sampleSiteIds.add(context.sampleSiteId);
            }
            if (context.samplingConfigurationId != null) {
                samplingConfigurationIds.add(context.samplingConfigurationId);
            }
        }

        Map<Id, Account> facilities = facilityIds.isEmpty() ? new Map<Id, Account>() : new Map<Id, Account>([
            SELECT Id, RecordType.DeveloperName, CategoryL1__c, BacteriologicalTestingLab__c
            FROM Account
            WHERE Id IN :facilityIds
            WITH USER_MODE
        ]);
        Map<Id, Schema.Location> sampleSites = sampleSiteIds.isEmpty() ? new Map<Id, Schema.Location>() : new Map<Id, Schema.Location>([
            SELECT Id, ParentAccount__c, SamplingReason__c, DrinkingWaterComponent__c,
                DrinkingWaterComponent__r.Type__c, DrinkingWaterComponent__r.RecordType.DeveloperName
            FROM Location
            WHERE Id IN :sampleSiteIds
            WITH USER_MODE
        ]);
        Map<Id, SamplingConfiguration__c> samplingConfigurations = samplingConfigurationIds.isEmpty()
            ? new Map<Id, SamplingConfiguration__c>()
            : new Map<Id, SamplingConfiguration__c>([
                SELECT Id, RecordType.DeveloperName, SampleSite__c, SubmittedforDWPA__c
                FROM SamplingConfiguration__c
                WHERE Id IN :samplingConfigurationIds
                WITH USER_MODE
            ]);

        for (RequisitionContext context : contexts) {
            context.facility = facilities.get(context.facilityId);
            context.sampleSite = sampleSites.get(context.sampleSiteId);
            context.samplingConfiguration = samplingConfigurations.get(context.samplingConfigurationId);
        }
    }
}
