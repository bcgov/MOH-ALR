/**********************************************************************************************
* @Author:      Accenture
* @Date:        15 Dec 2026
* @Description: Trigger on Lab_Test_Requested__c. All logic is in LabTestRequestedTriggerHandler.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                15 Dec -  EHIS-6224         -  Accenture   -  Before insert and before update for HealthAuthority__c.
                15 Dec -  EHIS-6224         -  Accenture   -  Duplicate check; before delete guard for default tests.
***********************************************************************************************/
trigger LabTestRequestedTrigger on Lab_Test_Requested__c (before insert, before update, before delete) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            LabTestRequestedTriggerHandler.beforeInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            LabTestRequestedTriggerHandler.beforeUpdate(Trigger.new, Trigger.oldMap);
        } else if (Trigger.isDelete) {
            LabTestRequestedTriggerHandler.beforeDelete(Trigger.old);
        }
    }
}