/**********************************************************************************************
* @Author:      Accenture
* @Date:        19 Dec 2026
* @Description: Returns the Lab Test Requisition record types available to the running user.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                19 Dec -  EHIS-6001/6295/6296 AC#1 - Accenture - Initial version.
                21 Dec -  EHIS-6001/6295/6296 AC#1 - Accenture - Return record type descriptions.
***********************************************************************************************/
public with sharing class PHOCSNewLabRequisitionController {

    public class RecordTypeResult {
        @InvocableVariable(label='Available Record Types' description='Lab Test Requisition record types the running user can create, sorted by label')
        public List<RecordType> recordTypes = new List<RecordType>();

        @InvocableVariable(label='Record Type Count' description='Number of available record types')
        public Integer recordTypeCount = 0;

        @InvocableVariable(label='Default Record Type Id' description='The user\'s default Lab Test Requisition record type if available, otherwise the first available one')
        public String defaultRecordTypeId;

        @InvocableVariable(label='Record Type Descriptions' description='Descriptions of the available record types, as |Id=Description|Name=Description| entries, read by the flow to show the selected record type\'s description')
        public String recordTypeDescriptions = '|';
    }

    /**
    * @author: Accenture
    * @date: 19 Dec 2026
    * @description: Active, non-master record types available to the running user.
    */
    @InvocableMethod(
        label='Get Available Lab Requisition Record Types'
        description='Returns the Lab Test Requisition record types the running user can create'
        category='PHOCS'
    )
    public static List<RecordTypeResult> getAvailableRecordTypes() {
        RecordTypeResult result = new RecordTypeResult();
        Map<Id, Schema.RecordTypeInfo> recordTypeInfosById =
            Schema.SObjectType.LabTestRequisition__c.getRecordTypeInfosById();

        for (RecordType recordType : [
            SELECT Id, toLabel(Name), DeveloperName, Description
            FROM RecordType
            WHERE SobjectType = 'LabTestRequisition__c' AND IsActive = true
            ORDER BY Name
        ]) {
            Schema.RecordTypeInfo recordTypeInfo = recordTypeInfosById.get(recordType.Id);
            if (recordTypeInfo == null || recordTypeInfo.isMaster() || !recordTypeInfo.isAvailable()) {
                continue;
            }
            result.recordTypes.add(recordType);
            String description = (recordType.Description ?? '').replace('|', '/') + '|';
            result.recordTypeDescriptions += recordType.Id + '=' + description + recordType.Name + '=' + description;
            if (recordTypeInfo.isDefaultRecordTypeMapping()) {
                result.defaultRecordTypeId = recordType.Id;
            }
        }

        result.recordTypeCount = result.recordTypes.size();
        if (result.defaultRecordTypeId == null && !result.recordTypes.isEmpty()) {
            result.defaultRecordTypeId = result.recordTypes[0].Id;
        }
        return new List<RecordTypeResult>{ result };
    }
}
