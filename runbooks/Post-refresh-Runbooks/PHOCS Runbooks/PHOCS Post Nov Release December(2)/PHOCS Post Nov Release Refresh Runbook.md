# PHOCS Post Refresh Runbook – Dec2

**VS Code folding shortcuts**

- Fold all                    :  Ctrl+K then Ctrl+0
- Unfold all                  :  Ctrl+K then Ctrl+J
- Show sections only (##)     :  Ctrl+K then Ctrl+2
- Show all steps (###)        :  Ctrl+K then Ctrl+3

## 1. PHOCS pre-requisites:

Total execution time ~ > [ ] ~10m 

### 0. [ ] Script for Steps 1 & 2 – Create Deployment User + data loading users and assign access (~5m)

***Details, settings and output messages: scripts/apex/README.md***

Run Commands (as your OWN user in the sandbox) : [Replace Username]

    Deploy Developer role:

    " sf project deploy start --source-dir "bcgov-source\core\main\default\roles\Developer.role-meta.xml" --target-org <your sandbox username> "

    Set EMAIL = '<your email>' in "scripts/apex/PostRefresh-1-AssignUserAccess.apex", then run:

    " sf apex run --file "scripts/apex/PostRefresh-1-AssignUserAccess.apex" --target-org <your sandbox username> | Select-String "POST-REFRESH" "

    Expected: every "VERIFY ..." line ends with OK. Then log in as the Deployment User for all later steps:

    " sf org login web --instance-url https://test.salesforce.com "

- In case of script failure → perform the manual Steps 1 & 2 below / re-run the script

### 1. [ ] Create Deployment User assigned with below Permissions & Developer role (~5m)

- Profile: System Admin 

[ ] Assign Permission Sets: 
                    Action Plans 
                    Document checklist 
                    DocGen Designer 
                    Docgen Designer Standard User  
                    Group membership  
                    OmniStudio User  
                    OmniStudio Admin 
                    Industries Visit  
                    Public Sector  
                    Interaction Summary 
                    EHIS Manage System Admin User PS 

[ ] To Deployment User assign 'Public Groups'

                    - ALR All Users PG 
                    - ALR Data Analyst Users PG 
                    - ALR Admin Users PG 
                    - EHIS Officer Users PG 
                    - EHIS Water Admin Users PG 
                    - EHISUsersPG 
                    - PHOCS BA and Officer FH PG 
                    - PHOCS BA and Officer IH PG 
                    - PHOCS BA and Officer Island PG 
                    - PHOCS BA and Officer NH PG 
                    - PHOCS BA and Officer VCH PG

[ ] Assign 'Permission Set Groups'

                    - EHIS ALR Admin PSG 
                    - EHIS ALR Data Analyst PSG 
                    - EHIS ALR Data Migration PSG 
                    - EHIS System Administrator PSG 
                    - EHIS Officer PSG 
                    - EHIS Business Admin PSG 
                    - PHOCSDairyBusinessAdminPSG 
                    - PHOCSDairyOfficerPSG 
                    - PHOCS System Administrator PSG

[ ] Assign Role to deployment user: " Developer role "

### 2. [ ] Create 2 users with "system admin profile" for loading ALR data and PHOCS data.

***NOTE: Do not use ALR DATA loading user for PHOCS and VICEVERSA (~ 5min)***

 **PHOCS User** : PHOCS Data loading User
- Profile: Sys Admin
- Permission Set Group: 
        EHIS Officer PSG
        EHIS Business Admin PSG
        PHOCS System Administrator PSG
        PHOCSDairyBusinessAdminPSG
        PHOCSDairyOfficerPSG 
- Public Group: 
        EHIS Officer Users PG
        EHIS Water Admin Users PG
        EHISUsersPG
        PHOCS BA and Officer FH PG
        PHOCS BA and Officer IH PG
        PHOCS BA and Officer Island PG
        PHOCS BA and Officer NH PG
        PHOCS BA and Officer VCH PG
- Permission set: 
        Action Plans
        Document checklist 
 
 **ALR User** : ALR Data loading User
- Profile: Sys Admin 
- Permission Set Group: 
        EHIS ALR Admin PSG
        EHIS ALR Data Analyst PSG
        EHIS System Administrator PSG
        EHIS ALR Data Migration PSG
- Public Group:
        ALR All Users PG
        ALR Data Analyst Users PG
        ALR Admin Users PG 
- Permission set: 
        Action Plans
        Document checklist

### 3. [ ] Checkout to "dev branch"

### 4. [ ] Move Below folders to "src-temp" folder

- bcgov-source/app-alr/main/default/actionPlanTemplates 
- bcgov-source\app-phocs\main\default\sharingRules\AccountAccountRelation.sharingRules-meta.xml

### 5. [ ] Verify Deployment User email for Sites:

*** <siteAdmin> & <siteGuestRecordDefaultOwner> fields email should contain '@gov.bc.ca'***

- Navigate to vscode and check for the path's and verify   

- bcgov-source\app-phocs\main\default\sites\phocsservices.site-meta.xml - 

- bcgov-source\app-phocs\main\default\sites\phocsportal.site-meta.xml 

### 6. [ ] EHIS-5185, 5570 ,6023 – Make sure email address is verified before starting the deployment window

- Setup -> Organization-Wide Email Addresses -> Add -> Display Name -> ”BC MOH PHOCS Support” 
        -> Email Address  : “EHIS.Project@gov.bc.ca” 
        -> Purpose        : "User Selection"
        -> Select Profiles: "system admin & EHIS Standard User 
        **Save** 

- Go to setup -> search -> organization-Wide Addresses → click on edit of “ALR Support” 
                -> Change to Email Address: ' hlth.assistedlivingregistry.test@hlthpss.gov.bc.ca '
                -> Select profiles        : ' System admin & MOH Standard User '
                **Save** 

***Note – Deployment will fail if step 2 and step 3 is not performed and email Id's should be in verified state***
 
- Request 'David.Surrao@gov.bc.ca' to forward verification emails for **PHOCS** 
- Request 'Mojataba' to forward verification emails for **ALR**

    ***Verify emails by clicking on the links forwaded.***

## 2. pre deployment steps:

### 1. [ ] Setup Email Deliverability 
- Setup -> Email Deliverability -> Select "All Email" and **Save**

### 2. [ ] Update RecordType for Inpsection Types:

- Run Query : " SELECT Id, Name FROM RecordType WHERE RecordType.Name = 'PHOCS Inspection Type' "
- Populate the 'recordtypeId' in the csv [Refer to PHOCS Inspection Type Folder]
- Mappings:
            Operation      : Insert
            Object         : Inspection Types
            Name           : Name
            RecordTypeId   : RecordTypeId
            ProgramArea__c : ProgramArea__c

### 3. [ ] Destructive deployment [Step needs to be updated]

Delete Action plan templates:  

Run Command : [Replace Username]

    " sf project deploy start --metadata-dir "destructive\destructive-APT\destructiveChanges.xml" --target-org gandloju.vishwantha@devops.com " 

### 4. [ ] Excecute all ALR post refresh steps, make sure ALR recordtype is populated for all objects during data load and for Action Plan templates , Document Templates

## 3. Deployment steps:

***Deployment Steps Excecution***
 

### 1. [ ] Deploy Assessment Questions & AssessmentQuestionSets

***Right click on below folders from vscode and select deploy to source:***

    "bcgov-source\app-phocs\main\default\AssessmentQuestions"
    “bcgov-source\app-phocs\main\default\AssessmentQuestionSets” 


### 2. [ ] Deployment Omni Studio components

***Execute below command from vscode: [Replace username]***

    " sf project deploy start --source-dir bcgov-source\app-alr\main\default\omniDataTransforms --source-dir bcgov-source\app-alr\main\default\omniIntegrationProcedures --source-dir bcgov-source\app-alr\main\default\omniScripts --source-dir bcgov-source\app-alr\main\default\OmniInteractionConfig --source-dir bcgov-source\app-alr\main\default\omniUiCard --source-dir bcgov-source\app-phocs\main\default\omniDataTransforms --source-dir bcgov-source\app-phocs\main\default\omniIntegrationProcedures --source-dir bcgov-source\app-phocs\main\default\omniScripts --source-dir bcgov-source\app-phocs\main\default\omniUiCard --source-dir bcgov-source\core\main\default\omniDataTransforms --source-dir bcgov-source\core\main\default\omniScripts --target-org gandloju.vishwantha@devops.com "

### 3. [ ] Validate Components (~30 m)

***Execute below command from vscode: [Replace username]***

" sf project deploy start --dry-run --source-dir bcgov-source --wait 30 --target-org gandloju.vishwantha@devops.com -l RunLocalTests -g " 

### 4. [ ] Deploy full repository (~25 min) or click on quick deployment under deployment status validated job

***Execute below command from vscode: [Replace username]***

" sf project deploy start --source-dir bcgov-source --wait 30 --target-org gandloju.vishwantha@devops.com -l RunLocalTests -g "

### 5. [ ] Deploy Account-Account relationship sharing rules (~3m)

Move file from " src-temp\main\default\AccountAccountRelation.sharingRules-meta.xml" to " bcgov-source\core\main\default\sharingRules "

Right click on file and deploy 

### 6. [ ] Right click and deploy from vscode [Deploy org specific files only]

***[Deploy org specific file while performing this step]***

- src-env-specific\phocsdev\main\default\customMetadata
- src-env-specific\phocsqa\main\default\customMetadata
- src-env-specific\phocsst\main\default\customMetadata
- src-env-specific\phocsuat\main\default\customMetadata

### 7. [ ] Right click and deploy from vscode [ Deploy org specific files only ]

- src-env-specific\qa\main\default\navigationMenus
- src-env-specific\st\main\default\navigationMenus
- src-env-specific\uat\main\default\navigationMenus
- src-env-specific\ci\main\default\navigationMenus

### 8. [ ] Deploy Decision Matrix and Upload related files then activate latest version.

Search for Business Rules Engine from App launcher.
**Navigate to**  
1. PHOCS Document Checklists Decision Matrix 
    In related tab: 
        –> Open active version of DM and Deactivate each **Active** version 
2. Similarly repeat for below decision matrices
        “ PHOCS Inspection Action Plan Template Decision Matrix ” 
        “ PHOCS Document Checklist Exemption ” 

[ ] Deploy: src-bre\main\default  

" src-bre\main\default\PhocsdecisionMatrixDefinition\PHOCS_Document_Checklists_Decision_Matrix.decisionMatrixDefinition-meta.xml "

" src-bre\main\default\PhocsdecisionMatrixDefinition\PHOCS_Document_Checklists.decisionMatrixDefinition-meta.xml "

" src-bre\main\default\PhocsdecisionMatrixDefinition\PHOCS_Inspection_Action_Plan_Template_Decision_Matrix.decisionMatrixDefinition-meta.xml "

### 9. [ ] Deploy Auth Providers and Update Consumer secrets. [EHIS-5788]

[ ] Deploy " src-env-specific\authproviders "

### 10. [ ] Move back ALR Action Plan Templates

***Note: Move back ALR actionplantemplate back to respective folder after deployment " bcgov-source/app-alr/main/default/actionPlanTemplates " ***

## 4. post deployment:
 
### 1. [ ] Search for Omni studio from App manager → OmniStudio → Flex cards → Open below Flex cards → Refresh the Flex cards [EHIS-4765,5174,5229,5208,5090,5660,5777,5900]

> PHOCSFacilityWaterSampleList  

> PHOCSOperatorFacilityDetail 

> PHOCSRegulatoryTransactionFeeItemDetail 

> PHOCSRegulatoryTransactionFeeDetails 

> PHOCS Submit A Feedback - Omnistudio → Omniscripts 

> PHOCS Facility Request Form - Omnistudio → Omniscripts 

> PHOCS Submit Complaint PDS - Omnistudio → Omniscripts 

> PHOCSOperatorFacilityDetail 

> PHOCSRegulatoryTransactionFeeItemDetail 

> PHOCSLabTestRequisition Details 

> PHOCSRegulatoryTransactionFeeDetails 

> PHOCSFacilityDetail  

> PHOCSSubstantiatedComplaintsDetails  

> PHOCSFSubstantiatedComplaintsList  

### 2. [ ] Delete below flows (no references) - Manual deletion

Setup -> Flows –> Click edit and open below flows –> **Deactivate** (if active) –> **Delete** 
 
 “ Populate Regulatory Code Violation RecordType ” 
 “ Phocs Update Regulatory Code Violation Flow ”

### 3. [ ] EHIS-4061 [Schedule a job]

- Navigate to Setup → Search for scheduled Jobs -> click on New → Enter details in screenshot mentioned in jira 

- Job Name              : OWL Retention Expiry Daily 
- Apex Class            : PHOCSExpireOWLRetentionScheduler
- Schedule Using        : Schedule Builder
- Frequnency            : Weekly [Select all days]
- Start                 : Date the job is configured
- End                   : 2099-12-31
- Preferred start time  : 1:00Am

### 4. [ ] EHIS-5935 [Scheduler Class Congiguration]

Navigation: Setup-> apex class → Schedule apex

            Name   : PHOCSRenewalManagmentMailJob 
            Class  : PHOCSRenewalMgmtEmailScheduler 
            Weekly : Select 'all days' 
            Time   : Select '3AM'
**Save**


### 5. [ ] EHIS-4781 [User email config in Sites]

[ ] Go to Quick find → Sites → click on phocsservices workspaces→ Go to “administration” → go to Emails -> add  
         " Gandloju.vishwantha@gov.bc.ca ”

[ ] Go to Quick find → Sites → click on Phocsportal workspaces → Go to “administration” → go to Emails ->add 
         " Gandloju.vishwantha@gov.bc.ca ”

### 6. [ ] EHIS-5792 [Assign 'PHOCS Services Guest User PSG' to 'Guest user' and add profiles in sites]

Run Command : [Replace Username]

    verify & confirm PSG status is 'UPDATED' by running below query:

    " sf data query --query "SELECT DeveloperName, Status FROM PermissionSetGroup WHERE DeveloperName = 'PHOCSServicesGuestUserPSG'" --target-org gandloju.vishwantha@devops.com "

    Assign PSG and verify Site members by running below query:

    " sf apex run --file "scripts/apex/EHIS-5792-AssignGuestUserPSG.apex" --target-org gandloju.vishwantha@devops.com | Select-String "USER_DEBUG" "

    Expected output:
            EHIS-5792 | PSG assigned to phocsservices Site Guest User.
            EHIS-5792 | VERIFY PSG on Guest user : OK
            EHIS-5792 | VERIFY phocsservices member profile "System Administrator" : OK
            EHIS-5792 | VERIFY phocsportal member profile "Customer Community Operator" : OK
            EHIS-5792 | VERIFY phocsportal member profile "System Administrator" : OK

- In case of script failure→ perform the manual step(s) below / re-run the script

    - VERIFY PSG on Guest user
        - Query: " SELECT Id, Name from User where Name ='phocsservices Site Guest User' "
            → Open user in new tab 
                → Go to “Permission Set Group“
                    → Click Edit → Add “ PHOCS Services Guest User PSG ” 
                        **Save** 

    - VERIFY phocsservices member profile
        - All sites –> phocsservices –> open workspaces –> click on Adminstration – Click Members 
                    –> select profiles:  " System Administrator "  
                        **save**

    - VERIFY phocsportal member profile
        - All sites –> phocsportal –> open workspaces –> click on Administration –> Click Members 
                    –> select profiles: " Customer community operator " , " System Administrator " 
                        **save**



### 7. [ ] EHIS-4351 - Publish Sites (will not be published until GoLive)

sf community publish --name "phocsservices" --target-org gandloju.vishwantha@devops.com
sf community publish --name "phocsportal" --target-org gandloju.vishwantha@devops.com 

### 8. [ ] EHIS-6015,5669 [List view refresh]

- Go to Public Complaint and open the **Public Complaint, Req, and Inquiry Intake** list view. 
- Click the Filter (funnel) icon. 
- Under Filter by Owner, select **My Public Complaints** -> Click Done and **Save**. 
- Again, open the Filter option and go to Filter by Owner. 
- Select **All Public Complaints (the original selection)** -> Click Done and **Save** again. 

Perform same for BLA:

- Go to **PHOCS Services** application-> Business License Application → List Views -> Open “ Application intake queue ” 
    -> click on filter icon → select “ My business license applications ” → **save**  
- Again, click on filter icon → select “ All business license applications ” → **save**  

### 9. [ ] Update URL for Trusted Domains 

Setup -> session settings -> Under "Trusted Domains" update the url to org specific (Replace org specific name in URL)

 " https://bcministryofhealth-environmentalh2--st.sandbox.lightning.force.com "

### 10. [ ] Fix the OmniStudio package omnistudio:DML currently not allowed error (1 min)

-> Switch to Classic Mode. 
    -> Click on the '+ sign' from the Tab Panel -> Search Documents -> Go to Documents.
        -> In the Document folders section, click the dropdown list and select Vlocity Document Uploads
                -> Click New Document.

Name and Unique Name :  **VlocityLogoDocumentUploads**

Attach the file [Any File/Image from your local] and **Save**. 

## 5. post data loading steps:

***Note: Perform all the steps with 'PHOCS data load user'***

### 1. [ ] EHIS-3862 create new record of Party Role Relationship

- From app launcher search for Object - Party Role Relationship  

            Related Role Name                  : Facility 
            Role Name                          : Facility 
            Relationship Object Name           : Account Account Relationship 
            Create Inverse Role Automatically  : Unchecked – save record. 

- After saving record open the same record to update the field 
- Select -> Related Inverse Record as  " < Facility-Facility-AAR > " 

### 2. [ ] Create 2 records for 'Work Area' Object

From app launcher search for Object **Work Area**

Click on new and Create below 2 records. 
    Record1: BCCDC Dairy Work Area 1
    Record2: BCCDC Dairy Work Area 2

### 3. [ ] Deploy and configure Action Plan templates.

[ ] ***EHIS-5330*** 

1. Food_Raw_Oyster_Inspection_Template_67aa66a3_3d73_11f1_9ef8_19d439aa1435 

2. Food_Raw_Shellfish_Inspection_Template_7fa75518_3d70_11f1_aead_2d61bdb4d921 

3. Food_Mobile_Inspection_Template_8acc0224_bcc9_11f1_9243_274e853e0296 

4. Food_RTE_Meat_Inspection_Template_5b8031e6_3979_11f1_b85b_155bc60c8054 

[ ] ***EHIS-5331*** 

5. Food_Premises_Inspection_Template_9e0fe163_3507_11f1_9dec_dfd5b93ceb71 

6.L1_Food_Services_Establishment_Inspection_T_e9ab0bba_3507_11f1_bfde_f59953bbd2f9 

7.L2_Temporary_Food_Service_Inspection_Templa_fb26d2f4_bcc9_11f1_92d7_4901705abedf 

[ ] ***EHIS-3533,4824,4603***
 
8. Child_Care_General_Inspection_Template_3f237db5_6e52_11f1_95d5_83d1cee972cd 

9. Child_Minding_Inspection_Template_e17b12ea_69c1_11f1_9973_3761bc4bdea1 

10.Child_Care_Radon_Lead_Inspection_Update_Tem_05a15026_69b9_11f1_9973_cfa9560dd832 

[ ] ***EHIS-4867***

11.Residential_Care_Inspection_template_46fdb3a2_7524_11f1_8572_a9631e3a1acc

[ ] ***EHIS-4237,4460,4569 : Deploy all Action Plan templates under the folder mentioned below***
 
- ActionPlanTemplates: " Phocs\main\default\DocumentChecklistTemplates " 
- ActionPlanTemplates: " Phocs\main\default\DairyTemplates "

***Note: Once all Action Plan Templates are deployed, run the query‘s***

Query 1 : " SELECT Id,Name,RecordType.Name,RecordTypeId from ActionPlanTemplate WHERE Status = 'Draft' "

Query 2 : " SELECT Id,Name FROM RecordType where Name = 'PHOCS Action Plan Template' "

- Copy the extracted records from Query 1. 
- Copy the **RecordTypeID** from Query 2. 
- Paste the **RecordTypeID** into the RecordTypeId field in Query 1. 
- Verify the 'PHOCS Action Plan Template' RecordTypeID is populated correctly.

        Object    : ActionPlanTemplate   
        Operation : Update 

-> Log in to Salesforce and open the App Launcher. Search and select **Action Plan Templates**. 
-> Open the required Action Plan Template record and click the dropdown and Select Sharing.
-> Under search select groups, assign the Public groups and provide appropriate access level, and click Save to grant access. 
***Do not activate the template*** 

> Read/Write Access 

Provide Read and Write access for the following Public Groups: 

PHOCS Business Admin and Officer PG 

PHOCS Data Load User PG 

PHOCS BA and Officer FH PG 

PHOCS Reporting User PG

PHOCS BA and Officer IH PG 

PHOCS BA and Officer Island PG 

PHOCS BA and Officer NH PG 

PHOCS BA and Officer VCH PG  

PHOCS Dairy Business Admin & Officer PG 

>> Read-Only Access 

Provide Read-only access for the following Public Groups: 

PHOCS Operator PG 

PHOCS Dairy Reporting User 

PHOCS Dairy Reporting User 

PHOCS All HA Reporting Users PG  

### 4. [ ] EHIS-4343, 4365, 4569, 4619, 5080 //[Decision matrix Csv files Upload]

App Launcher -> Business Rules Engine and navigate to the required decision matrices link to upload csv files 

**Steps** : 
1. Open PHOCS Document Checklists Decision Matrix from the Related tab. 
2. Open the active version and note the version number in Notepad.
3. Click Edit and Uncheck the **Active** checkbox, and **save** the changes. 
4. Click on upload csv , after successful upload and **activate** the correct version. 
5. Upload this file with name " PHOCS Document Checklists "

-> Repeat the same steps for PHOCS Inspection Action Plan Template Decision Matrix. 

-> Repeat the same steps for PHOCS Document Checklist Exemption.

### 5. [ ] Upload Document Templates with RecordTypeId populated

-> Navigate to Phocs services app from app launcher 
–> Search for document template designer 
-> Click on import Json for all templates from vscode select the json file from path 
        " MOH-ALR\PHOCS-Docgentemplates " 
-> Open the template imported  , Click on replace file 
-> Browse and select the word document as mentioned below
-> Replace  all templates with word document for templates check below under “Name”, 
-> Don't activate any of the templates, after importing all templates, 

**EHIS-4931**
--> PHOCS Food Premise Document Template.json  
--> PHOCS Food Premise Operating Permit Template.docx 

**EHIS-5327** 
--> Temporary Food Premise Operating Permit.json - 
--> PHOCS Temp Food Premise Permit Template.docx 

-->PHOCS Pool Construction Permit Template.json 
--> PHOCSPoolConstructionPermitTemplate.docx 

**EHIS-5159**
--> PHOCSPoolOperatingPermitTemplate.json 
--> PHOCS Pool Operating Permit Document Template.docx 

**EHIS-5154**
--> PHOCS Residential Care License Template.json 
--> PHOCS_ResidentialCare_Licence_Template.docx
 
**EHIS-5227**
--> PHOCSConstructionPermitforWaterSupplySystem.json 
--> PHOCSConstructionPermitTemplate.docx 
 
**EHIS-5326**
--> PHOCSDWSOperatingPermitTemplate.json
--> PHOCSDrinkingWaterPermitTemplate.docx 

**EHIS-5153**
--> PHOCSChildcareLicenseTemplate.json  
--> PHOCS_ChildCare_Licence_Template.docx 

**EHIS-5244**
--> PHOCSIndustrialCampSewerageApprovalTemplate.json 
--> PHOCS_Industrial_Camp_Sewerage_System_of_Approval.docx

--> PHOCSInvoiceTemplate.json 
--> PHOCSInvoiceTemplate.docx 

--> PHOCSInvoiceTemplate.json 
--> PHOCSInvoiceTemplate.docx 

**EHIS-4986**
--> PHOCSReceiptTemplate.json  
--> PHOCSReceiptTemplate.docx 

**EHIS-5302**
--> PHOCSSewerageHoldingTankConstructionPermitTemplate.json  
--> PHOCS Sewerage Holding Tank Construction Permit Template. 

**EHIS-5224**
--> PHOCSSourceWaterEvaluationTemplate.json 
--> PHOCS_WaterSourceEvaluation_Template.docx 

**EHIS-5550**
--> PHOCSWaterBacteriologyRequisition.json 
-->PHOCS Water Bacteriology Requisition Template.docx 
 
**EHIS-5521**
--> PHOCS Inspection Report.json 
--> PHOCSInspReportTemplate.docx 

--> PHOCS Inspection Report Tobacco and Vapour.json
--> PHOCSInspReportCCFLTemplate.docx 

--> PHOCS Inspection Report Child_Residential Care.json
--> PHOCSInspReportT&VTemplate.docx 

### 6. [ ] Docgen Template Import json first and replace with word document

-> BCCDC Dairy Worker Licence Document Template
-> PHOCS Dairy Plant License Document Template
-> PHOCSDairyInspectionReport
-> PHOCSInvoiceBCCDCTemplate
-> PHOCSReceiptBCCDCTemplate

***Don't activate the templates, after importing all templates.***

Run Query: " SELECT Id , Name, RecordType.Name , RecordTypeId , Status , IsActive from DocumentTemplate  WHERE Status = 'Draft' "

>> Copy extract in excel and populate the phocs record type Id for the loaded templates, if PHOCS Document Template record type ID is already populated ignore 

>> Perform update operation once successful result run the query again to see recordtypeId populated and activate all templates from app laucher under action plan templates 

### 7. [ ] EHIS-  5727 [Lab test master list data records]

Run the Query:  

    " SELECT Id, Name, DeveloperName, SobjectType FROM RecordType WHERE DeveloperName = 'PHOCSLabTestMasterList' " 

-> Copy the Record Type ID and populate the RecordTypeId column in the CSV file. Save and upload the CSV using the following Data Import settings: 

    Operation      : Insert 
    Object         : Lab Test Master List 
    Field Mappings : 

        Test Name     → Test Name 
        Active__c     → Active__c 
        RecordTypeId  → Record Type ID 
        ExternalId__c → ExternalId__c 

### 8. [ ] EHIS-5849 [Load the new Hierarchy values]

***Load level -1, level-2, level-3, level-4 csv's by following below steps***

-> Execute the following SOQL query to retrieve the Record Type ID: 

     " SELECT Id, Name from RecordType where Name = 'PHOCS HA Hierarchy' " 

-> Copy the retrieved Record Type ID. 
-> Populate the RecordTypeId column in the CSV file with the copied ID. 
-> Save the CSV file and upload.

-> Retrieve PHOCS Hierarchy RecordTypeId and update in level-1 and perform insert operation object account
-> Retrieve PHOCS Hierarchy RecordTypeId and update in level-2 and perform insert operation object account
-> In level-2 map ParentId's from level-1 and perform update operation for level-2 Id's and Parent Id's
-> Retrieve PHOCS Hierarchy RecordTypeId and update in level-3 and perform insert operation object account
-> In level-3 map ParentId's from level-2 and perform update operation for level-3 Id's and Parent Id's
-> Retrieve PHOCS Hierarchy RecordTypeId and update in level-4 and perform insert operation object account
-> In level-4 map ParentId's from level-3 and perform update operation for level-4 Id's and Parent Id's

**Data Import Details:**
    Operation     : Insert 
    Object        : Account 
    Field Mappings:
            Name         -> Name
            Type         -> Type
            RecordTypeId -> PHOCS HA Hierarchy RecordTypeId
            Status       -> Status__c

Mapping :
    Operation: Update 
    Object: Account 
    ID - Id
    ParentId - ParentId

## 6. Data load steps for Dairy and ccfl , CCR, rcr, exemptioncodes

>>Note perform all the steps with phocs data load user

### 1. [ ] Load Inspection Questions for Program Areas use data loading file from the sharepoint folder and instructions are mentioned within the folder

1. Child Care 
2. Food 
3. Residential Care
4. Dairy

>> This step has to perform after child care and residential care data load 

### 2. [ ] EHIS-4898 – CCALA , CCLR , RCR codes

> Query - select Id , Name from RegulatoryAuthority where Name = 'Child Care Licensing Regulation' 
> Populate RegulatoryAuthorityId in csv and  

> Open Jira for steps EHIS-4898 

> Check for recordtypeId and if it present as well cross-check with below, 
SELECT Id, Name, DeveloperName FROM Recordtype WHERE SobjectType  = 'RegulatoryCode' AND Name = 'PHOCS Regulatory Code' 

> Mapping: 
Object - RegulatoryCode
Map the fields --> Id , Name , Subject , Description , RecordTypeId , RegulatoryAuthorityId , RegulatoryCodeDescription__c , Type , EffectiveFrom 

### 3. [ ] EHIS-5393 -Exemption codes link

> select Id , Name from RegulatoryAuthority where Name = 'Director of Licensing Standards of Practice' 

> SELECT Id, Name, DeveloperName FROM Recordtype WHERE SobjectType  = 'RegulatoryCode' AND Name = 'PHOCS Regulatory Code' 

> Copy Id from above query and past in csv under RegulatoryAuthorityId  & RecordTypeId and save it  
> Perform Insert operation for the fields 

Mappings:
Object - Regulatorycode
Name	 
Subject	 
Description	 
RegulatoryCodeDescription__c	 
RegulatoryAuthorityId	 
Type	 
EffectiveFrom	 
RecordTypeId	 
ExemptionFacilityType__c 

### 4. [ ] Since the Assessment Task Definition becomes greyed out after deployment under Action Plan templates , we need to edit and relink the existing assessment task definitions to restore the correct associations before activating each template.

- Load all Program Areas data into the system. 
- open Action Plan Templates from App launcher 
- Open each template one by one which is deployed 
- Navigate to Assessment Task Definition. 
- Click Edit for each assessment task. 
- Search for the same existing assessment task. 
- Select and relink the corresponding task definition. 
- Repeat this process for every assessment task in each template. 
- Save the changes , activate the template. 

> All Action Plan Templates should have their Assessment Task Definitions correctly relinked and should be activated successfully. 

### 5. [ ] Run the Query

SELECT Id, Name, Description FROM AssessmentTaskDefinition WHERE CreatedDate = TODAY 

> Query the Assessment Task Definition records and retrieve their Record IDs along with the Description field. Remove the existing data from the Description column in the CSV file, keeping it blank. Upload the CSV and perform the Update operation by mapping the Id and Description fields to clear the existing Description values. 

### 6. [ ] Use Data loading files folder for the files to insert

load Regulatory Authority 

- Log in to the target Salesforce environment. 
- open Salesforce Data Loader or any other available data export tool and execute the following SOQL query to export the existing records: 

> SELECT Id, Name, RecordType.Name FROM RegulatoryAuthority WHERE RecordType.Name = 'PHOCS Regulatory Authority' 

- Once the export is complete, perform a VLOOKUP using the Name field in the PHOCS Regulatory Authority CSV Load file(Link: PHOCS Regulatory Authority CSV load.csv) and the Name field in the exported CSV file to retrieve the corresponding Salesforce IDs. 

- Once the Salesforce IDs have been retrieved, compare the remaining records that do not have Salesforce IDs using the Name field as a cross-reference to ensure that no records are missed. 

- Copy the records that do not have Salesforce IDs into a new CSV file and save it with the following name: Pending PHOCS Regulatory Authority CSV Load.csv 

- Execute the following SOQL query to retrieve the Record Type ID: 

- SELECT Id, Name, SObjectType FROM RecordType WHERE Name = 'PHOCS Regulatory Authority' AND SObjectType = 'RegulatoryAuthority' 

- Populate the retrieved Record Type ID in Column C of the CSV file. Delete Column B so that the file contains only two columns. Save the updated CSV file, which is now ready for data loading. 

- Open Salesforce Data Loader or any other available data import tool and load the above CSV file into the RegulatoryAuthority object using the following field mappings: 

Name → Name 
RecordTypeId → RecordTypeId 
Verify that all records have been successfully loaded into Salesforce. 

2. Regulatory Authorization Type 

- Log in to the target Salesforce environment. 

- Open Salesforce Data Loader or any other available data export tool and execute the following SOQL query to export the existing records: 

> SELECT Id, Name, IssuingDepartment.Name, IssuingDepartmentId, RegulatoryAuthCategory, RecordType.Name FROM RegulatoryAuthorizationType WHERE RecordType.Name = 'PHOCS Regulatory Authorization Type' 

- Once the export is complete, perform a VLOOKUP using the Name field in the Regulatory Authorization Type CSV file(Link: Regulatory Authorization Type CSV.xlsx) and the Name field in the exported CSV file to retrieve the corresponding Salesforce IDs. 

- Once the Salesforce IDs have been retrieved, compare the remaining records that do not have Salesforce IDs using the Name field as a cross-reference to ensure that no records are missed. 

- Copy the records that do not have Salesforce IDs into a new CSV file and save it with the following name: Pending PHOCS Regulatory Authorization Type CSV Load.csv 

- Execute the following SOQL query to retrieve the Record Type ID: 

> SELECT Id, Name, SObjectType FROM RecordType WHERE Name = 'PHOCS Regulatory Authorization Type' AND SObjectType = 'RegulatoryAuthorizationType' 

- Populate the retrieved Record Type ID in Column E of the CSV file. 

- Populate Column B with the corresponding RegulatoryAuthorityId, which represents the Issuing Department. 

- Open Salesforce Data Loader or any other available data export tool and execute the following SOQL query to export the existing Regulatory Authority records: 

>SELECT Id, Name, RecordType.Name FROM RegulatoryAuthority WHERE RecordType.Name = 'PHOCS Regulatory Authority' 

- Once the export is complete, perform a VLOOKUP using the IssuingDepartment.Name field in the Regulatory Authorization Type CSV file and the Name field in the exported Regulatory Authority CSV file to retrieve the corresponding Salesforce IDs. 

- Once the Salesforce IDs have been retrieved, compare the remaining records that do not have Salesforce IDs using the Name field as a cross-reference to ensure that no records are missed. 

- Copy the retrieved Salesforce IDs and use Paste Special → Values to replace the formulas in the IssuingDepartmentId column. Save the updated CSV file, which is now ready for data loading. 

- Open Salesforce Data Loader or any other available data import tool and load the above CSV file into the RegulatoryAuthorizationType object using the following field mappings: 

Name → Name 
RecordTypeId → RecordTypeId 
IssuingDepartmentId → IssuingDepartmentId 
RegulatoryAuthCategory → RegulatoryAuthCategory 

Verify that all records have been successfully loaded into Salesforce. 
 
>> Verification Steps 

> Ensure that the Description field is empty for all AssessmentTaskDefinition records. 

> During deployment, all Action Plan Templates may appear greyed out. Ensure that they are relinked and published. Verify that all PHOCS Action Plan Templates have the PHOCS Record Type ID populated, are activated, and have the required sharing access configured. 

> Ensure that all PHOCS DocGen Templates have the PHOCS Record Type ID populated and are activated. 

> Ensure that DocGen Template Library access is granted to all PHOCS users. 

> Ensure that all Decision Matrix Definition files are uploaded using the provided CSV files and are activated. 

> Ensure that all child Assessment Indicator records with the Boolean data type, loaded during the PRD deployment window, have their Parent IDs populated. 

