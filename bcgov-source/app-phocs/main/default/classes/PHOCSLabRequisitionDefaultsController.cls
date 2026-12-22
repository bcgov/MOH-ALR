/**********************************************************************************************
* @Author:      Accenture
* @Date:        19 Dec 2026
* @Description: Invocable action returning default field values (JSON) for a new Lab Test Requisition.
* @Revision(s): [Date] - [Change Reference] - [Changed By] - [Description]
                19 Dec -  EHIS-6001/6295/6296 - Accenture - Initial version.
***********************************************************************************************/
public with sharing class PHOCSLabRequisitionDefaultsController {

    public class Request {
        @InvocableVariable(label='Record Type Id' description='Selected Lab Test Requisition record type' required=true)
        public String recordTypeId;

        @InvocableVariable(label='Facility Id' description='Facility (Account) the requisition is for')
        public String facilityId;

        @InvocableVariable(label='Sampling Site Id' description='Sampling Site (Location), when launched from a Sampling Site or Sampling Configuration')
        public String sampleSiteId;

        @InvocableVariable(label='Sampling Configuration Id' description='Sampling Configuration, when launched from a Sampling Configuration')
        public String samplingConfigurationId;
    }

    public class Result {
        @InvocableVariable(label='Default Field Values' description='JSON object of field API name to default value')
        public String defaultFieldValues;
    }

/**
* @author: Accenture
* @date: 19 Dec 2026
* @description: Returns one Result per Request.
* @Modification Log: [Date] - [Change Reference] - [Changed By] - [Description]
*/
    @InvocableMethod(
        label='Get Lab Requisition Default Values'
        description='Returns the default field values of a new Lab Test Requisition as JSON'
        category='PHOCS'
    )
    public static List<Result> getDefaultFieldValues(List<Request> requests) {
        List<PHOCSLabRequisitionDefaultsService.RequisitionContext> contexts =
            new List<PHOCSLabRequisitionDefaultsService.RequisitionContext>();
        for (Request request : requests) {
            contexts.add(new PHOCSLabRequisitionDefaultsService.RequisitionContext(
                toId(request.recordTypeId),
                toId(request.facilityId),
                toId(request.sampleSiteId),
                toId(request.samplingConfigurationId)
            ));
        }

        PHOCSLabRequisitionDefaultsService.buildDefaultFieldValues(contexts);

        List<Result> results = new List<Result>();
        for (PHOCSLabRequisitionDefaultsService.RequisitionContext context : contexts) {
            Result result = new Result();
            result.defaultFieldValues = context.toJson();
            results.add(result);
        }
        return results;
    }

    private static Id toId(String value) {
        return String.isBlank(value) ? null : Id.valueOf(value);
    }
}
