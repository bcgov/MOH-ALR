public with sharing class MCMS_SMS_Email_Wrapper 
{
    public class EmailInputWrapper
    {
        public List<String> toAddress{get; set;}
        public String subject{get; set;}
        public String body{get; set;}
        public String messageId{get; set;}
        public String fromAddress{get; set;}
    }
    
    public class SMSInputWrapper
    {
        public String toPhone{get; set;}
        public String body{get; set;}
        public String fromPhone{get; set;}
    }
    
    public class EmailLoadWrapper
    {
        public String from_x{get; set;}
        public String messageId{get; set;}
        public Email email{get; set;}
    }
    
    public class Email
    {
        public List<String> to{get; set;}
        public String body{get; set;}
        public String subject{get; set;}
        public String bodyType{get; set;}
    }
    
    public class SmsLoadWrapper
    {
        public String from_x{get; set;}
        public String messageId{get; set;}
        public SMS sms{get; set;}
    }
	
    public class SMS
	{
        public String to{get; set;}
      	public String body{get; set;}
    }
    
    public class RequestWrapper
	{
        public String endpoint{get; set;}
      	public String method{get; set;}
        public String contentType{get; set;}
        public String authorization{get; set;}
        public String body{get; set;}
    }
}
