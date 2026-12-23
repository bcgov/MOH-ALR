global class MCMS_InboundReqWrapper
{
    
    public String mcmsId {get;set;}
	public String messageId{get;set;}
	public String channel{get;set;}
	public String traceId{get;set;}
	public String senderCode{get;set;}
	public Body body{get;set;}
	public String adapter{get;set;}
	public Integer expireTime{get;set;}
	public String created{get;set;}
	public String shortDate{get;set;}
	public String timestamp{get;set;}

	public class Body {
		public String destination{get;set;}
		public String callbackType{get;set;}
		public String callbackDetail{get;set;}
		public String destinationIpAddress{get;set;}
		public String bouncetype{get;set;}
		public String bouncesubtype{get;set;}
		public String complaintSubtype{get;set;}
		public String smsCountryCode{get;set;}
		public String smsNumberOfMsgParts{get;set;}
		public String smsOriginationPhoneNumber{get;set;}
	}

	
	public static MCMS_InboundReqWrapper parse(String json) {
		return (MCMS_InboundReqWrapper) System.JSON.deserialize(json, MCMS_InboundReqWrapper.class);
	}
    
}