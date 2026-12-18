/**********************************************************************************************
* @Author:      Accenture 
* @Date:        30 Oct 2025
* @Description: The purpose of this Trigger is to trigger on particular events
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]   
                30 Oct -  PHOCS-402         -  Accenture   -  Update Owner to Queue for PHOCS Web PC records.
                21 july -  EHIS- 3081       - Accenture - health authority update
                15 Dec -  EHIS-6224         -  Accenture   -  After insert/update: default lab tests for active PHOCS Sampling Sites.
***********************************************************************************************/
trigger LocationTrigger on Location (before insert, before update, after insert, after update) {

if(Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate )){
        PhocsHealthAuthorityHandler.populateHealthAuthority(Trigger.new);         
    }
    
    if(Trigger.isAfter && Trigger.isInsert){
        LocationTriggerHandler.afterInsert(Trigger.new);
    }

    if(Trigger.isAfter && Trigger.isUpdate){
        LocationTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
    }

}