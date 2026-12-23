/**************************************************************************************************************
* @Author:      Accenture
* @Date:        16-Feb 2024
* @Description: MCMS_Communications class called from trigger
* @Revision(s): 16-Feb 2024 - DHSOPR-8038 - [Developer] - [Description]

***************************************************************************************************************/
public class MCMS_Communications extends fflib_SObjectDomain {
public MCMS_Communications(List<MCMS_Communication__c> sObjectList) {
        super(sObjectList);        
    }
    public override void onBeforeInsert() {
        MCMS_CommunicationsService.updateOwner(Trigger.new);
    }
    public override void onAfterUpdate(Map<Id, SObject> existingRecords) {
        MCMS_CommunicationsService.createRelatedTask(Trigger.new, (Map<Id,MCMS_Communication__c>) existingRecords);
    }
    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> sObjectList) {
            return new MCMS_Communications(sObjectList);
        }
    }
}