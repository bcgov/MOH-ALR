/*********************************************************************************************************
* Class Name: MCMS_CommunicationSelector
* Purpose: Used to make select MCMS_Communication records
* Created By: Accenture
* Created For: Created As part of DHSOPR-8237
* ********************************************************************************************************/
public inherited sharing class MCMS_CommunicationSelector extends fflib_SObjectSelector {
public Schema.SObjectType getSObjectType() {
        return MCMS_Communication__c.SObjectType;
    }
   /* public static MCMS_CommunicationSelector newInstance() {
        //return (MCMS_CommunicationSelector) PCR_Application.Selector.newInstance(MCMS_Communication__c.SObjectType);
    }*/
    public List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{ MCMS_Communication__c.Id };
    }
    public MCMS_Communication__c selectByCommId(String commId) {
        return Database.query(
            newQueryFactory()
                .selectField('Id')
                .selectField('Delivery_Status__c')
                .selectField('MCMSId__c')
                .setCondition('Id =: commId')
                .toSOQL()
        );
    }

}