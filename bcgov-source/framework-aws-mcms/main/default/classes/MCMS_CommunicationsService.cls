/**************************************************************************************************************
* @Author:      Accenture
* @Date:        16-Feb 2024
* @Description: MCMS_CommunicationsService - Service class 
* @Revision(s): 16-Feb 2024 - DHSOPR-8038 - [Developer] - [Description]

***************************************************************************************************************/
public with sharing class MCMS_CommunicationsService {   
/**************************************************************************************************************
* @Author:      Accenture
* @Date:        16-Feb 2024
* @Description: createRelatedTask - validates the condition to create Tasks for attachment related records
* @Revision(s): 16-Feb 2024 - DHSOPR-8038 - [Developer] - [Description]

***************************************************************************************************************/    
    public static void createRelatedTask(List<MCMS_Communication__c> newRecs,Map<Id,MCMS_Communication__c> oldRecs){
        try{
            Id AttCsTskRecType = MCMS_SMS_Email_Constant.ATTACHMENT_CASE_TASK_RECORDTYPEID;
            User owner = PCR_Utility.getOwnerRecord();
            List<Task> lsTasks= new List<Task>();
            Set<Id> hcpfIdSet = new Set<Id>();
            Set<Id> commIdSet = new Set<Id>();
            // Initialize the task map
            Map<Id, Task> taskMap = new Map<Id, Task>();
            for(MCMS_Communication__c mcomm: newRecs){
                Boolean isStatusUpdated = mcomm.Delivery_Status__c != oldRecs.get(mcomm.id)?.Delivery_Status__c && mcomm.Delivery_Status__c !=MCMS_SMS_Email_Constant.STATUS_SENT && mcomm.Communication_Type__c==MCMS_SMS_Email_Constant.COMMTYPE;
                Boolean isParentHcpf = isStatusUpdated && ((Id)mcomm.Parent_Id__c)?.getSObjectType().getDescribe().getName() == PCR_constants.HEALTHCAREPRACTITIONERFACILITY;
                if(isparentHcpf){
                    hcpfIdSet.add(mcomm.Parent_Id__c);
                }
                else if(isStatusUpdated){
                    commIdSet.add(mcomm.Id);
                }
            }
            for (MCMS_Communication__c mcomm : newRecs) {
                if (hcpfIdSet.contains(mcomm.Parent_Id__c) || commIdSet.contains(mcomm.Id)) {
                    Task taskRec = new Task();
                    if(mcomm.Type__c == PCR_Constants.MANUAL){
	                    taskRec = setTaskValues(mcomm, AttCsTskRecType,mcomm.CreatedById);                        
                    }
                    else{
                    	taskRec = setTaskValues(mcomm, AttCsTskRecType,owner.Id);                        
                    }

                    // If the Parent_Id__c is in hcpfIdSet, set WhoId from the map
                    if (hcpfIdSet.contains(mcomm.Parent_Id__c)) {
                        Map<Id,HealthcarePractitionerFacility> hcpfMap = new Map<Id,HealthcarePractitionerFacility>(PCR_HCPractitionerFacilitySelector.newInstance().getHCPFRecordsByIdSet(hcpfIdSet));
                        taskRec.WhoId = hcpfMap.containsKey(mcomm.Parent_Id__c) ? hcpfMap.get(mcomm.Parent_Id__c).PractitionerId : taskRec.WhoId;
                    }
                    // Check if a task with the same Id already exists in the map
                    Task existingTask = taskMap.get(mcomm.Id);
                    if (existingTask == null || existingTask.Status != taskRec.Status) {
                        taskMap.put(mcomm.Id, taskRec);
                    }
                }
            }
            // Perform upsert operation using MCMS recordId as the external ID field
            Database.upsert(taskMap.values(), false);
        }catch(Exception e){
            LogService.logAndPublish('MCMS_CommunicationsService', 'createRelatedTask', null, e);
        }
    }
    
/**************************************************************************************************************
* @Author:      Accenture
* @Date:        16-Feb 2024
* @Description: setTaskValues - to set Task values 
* @Revision(s): 16-Feb 2024 - DHSOPR-8038 - [Developer] - [Description]
* @Revision(s): 29-Feb 2024 - DHSOPR-8028
***************************************************************************************************************/  
    public static Task setTaskValues(MCMS_Communication__c mcmsRecord,Id recordTypeId, Id ownerId){
        Task newTask = new Task(
            Subject = mcmsRecord.Subject__c,  
            WhatId = mcmsRecord.Parent_Id__c,
            OwnerId = ownerId, 
            Type = mcmsRecord.Type__c,
            Recipient_Email__c = mcmsRecord.Recipient_Email__c,
            RecordTypeId = recordTypeId,
            Status = mcmsRecord.Delivery_Status__c,
            Description = mcmsRecord.Description__c);
        return newTask;
    }    
    /*********************************************************************************************************
  * Method Name: updateOwner
  * Purpose: Used to update MCMS_Communication__c record with systemDataOwner.
  * Created By: Accenture
  * Created For: DHSOPR-13350.
  * ********************************************************************************************************/
    public static void updateOwner(List<MCMS_Communication__c> mcmsCommunications){
        new PCR_Utility().updateOwnerDetails(mcmsCommunications);
    }
}
