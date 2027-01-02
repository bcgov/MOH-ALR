// Post refresh – Section 1, Steps 1 & 2: creates the Deployment, PHOCS and ALR data loading users
// (System Administrator) and assigns their PSGs, Public Groups and the Developer role (Deployment User).
//
// Before : set EMAIL; deploy the Developer role. Username = EMAIL.<suffix>.<sandbox>
// Run    : as your own user - sf apex run --file "scripts/apex/PostRefresh-1-AssignUserAccess.apex" --target-org <username> | Select-String "POST-REFRESH"
// Output : VERIFY ... OK = done; WARNING / MISSING / FAILED = needs action. Sandbox only; safe to re-run.

String EMAIL = 'chandrahas.r.bireddy@accenture.com';
Boolean REACTIVATE_INACTIVE_USERS = false;   // true = re-activate existing inactive users (set after the script reports them)

//                                             Username suffix       First name    Last name
Map<String, List<String>> USERS = new Map<String, List<String>>{
    'DEPLOYMENT_USER'      => new List<String>{ 'deploymentuser',     'Deployment', 'User' },
    'PHOCS_DATA_LOAD_USER' => new List<String>{ 'phocsdataloaduser',  'PHOCS',      'Data Load User' },
    'ALR_DATA_LOAD_USER'   => new List<String>{ 'alrdataloaduser',    'ALR',        'Data Load User' }
};
String TIME_ZONE = 'America/Los_Angeles';   // Pacific time
String LOCALE    = 'en_CA';
String LANGUAGE  = 'en_US';

Map<String, List<String>> permissionSetGroups = new Map<String, List<String>>{
    'DEPLOYMENT_USER' => new List<String>{
        'EHIS ALR Admin PSG', 'EHIS ALR Data Analyst PSG', 'EHIS ALR Data Migration PSG',
        'EHIS System Administrator PSG', 'EHIS Officer PSG', 'EHIS Business Admin PSG',
        'PHOCSDairyBusinessAdminPSG', 'PHOCSDairyOfficerPSG', 'PHOCS System Administrator PSG' },
    'PHOCS_DATA_LOAD_USER' => new List<String>{
        'EHIS Officer PSG', 'EHIS Business Admin PSG', 'PHOCS System Administrator PSG',
        'PHOCSDairyBusinessAdminPSG', 'PHOCSDairyOfficerPSG' },
    'ALR_DATA_LOAD_USER' => new List<String>{
        'EHIS ALR Admin PSG', 'EHIS ALR Data Analyst PSG', 'EHIS System Administrator PSG',
        'EHIS ALR Data Migration PSG' }
};
List<String> phocsGroups = new List<String>{
    // API names: the labels of these 3 groups differ from the runbook names
    'EHIS_Officer_Users_PG', 'EHIS_Water_Admin_Users_PG', 'EHISUsersPG',
    'PHOCS BA and Officer FH PG', 'PHOCS BA and Officer IH PG', 'PHOCS BA and Officer Island PG',
    'PHOCS BA and Officer NH PG', 'PHOCS BA and Officer VCH PG' };
List<String> alrGroups = new List<String>{ 'ALR All Users PG', 'ALR Data Analyst Users PG', 'ALR Admin Users PG' };
List<String> deploymentGroups = new List<String>(alrGroups);
deploymentGroups.addAll(phocsGroups);
Map<String, List<String>> publicGroups = new Map<String, List<String>>{
    'DEPLOYMENT_USER'      => deploymentGroups,
    'PHOCS_DATA_LOAD_USER' => phocsGroups,
    'ALR_DATA_LOAD_USER'   => alrGroups
};
String DEPLOYMENT_ROLE = 'Developer';
String P = 'POST-REFRESH 1 ';

// ---------- Safety: sandbox only; sandbox name for usernames ----------
if (![SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox) {
    System.debug(P + 'STOPPED - this script only runs in a sandbox');
    return;
}
String sandboxName = System.DomainParser.parse(URL.getOrgDomainUrl()).getSandboxName().toLowerCase();
System.debug(P + 'Sandbox: ' + sandboxName);
String userEmail = EMAIL.trim().toLowerCase();
if (String.isBlank(userEmail) || userEmail.startsWith('<') || !userEmail.contains('@')) {
    System.debug(P + 'STOPPED - set EMAIL at the top of the script');
    return;
}

// ---------- Create / re-activate the users ----------
// Access set -> username, in run order
Map<String, String> usernameByAccessSet = new Map<String, String>();
Id sysAdminProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id;
for (String accessSet : USERS.keySet()) {
    List<String> cfg = USERS.get(accessSet);
    String username = userEmail + '.' + cfg[0] + '.' + sandboxName;
    usernameByAccessSet.put(accessSet, username);

    List<User> existing = [SELECT Id, IsActive FROM User WHERE Username = :username LIMIT 1];
    if (!existing.isEmpty()) {
        if (!existing[0].IsActive && !REACTIVATE_INACTIVE_USERS) {
            System.debug(P + '[' + accessSet + '] WARNING - user exists but is INACTIVE: ' + username
                + ' - to re-activate it, set REACTIVATE_INACTIVE_USERS = true and re-run');
        } else if (!existing[0].IsActive) {
            try {
                update new User(Id = existing[0].Id, IsActive = true);
                System.debug(P + '[' + accessSet + '] User re-activated: ' + username);
            } catch (Exception e) {
                System.debug(P + '[' + accessSet + '] FAILED to re-activate ' + username + ' - ' + e.getMessage());
            }
        } else {
            System.debug(P + '[' + accessSet + '] User already exists: ' + username);
        }
        continue;
    }
    User nu = new User(
        Username = username, Email = userEmail, FirstName = cfg[1], LastName = cfg[2],
        Alias = (cfg[1].left(1) + cfg[2].replace(' ', '')).left(8).toLowerCase(),
        CommunityNickname = (userEmail.substringBefore('@') + '.' + cfg[0] + '.' + sandboxName).left(40),
        ProfileId = sysAdminProfileId, TimeZoneSidKey = TIME_ZONE, LocaleSidKey = LOCALE,
        LanguageLocaleKey = LANGUAGE, EmailEncodingKey = 'UTF-8', IsActive = true);
    Database.DMLOptions opts = new Database.DMLOptions();
    opts.EmailHeader.triggerUserEmail = true;   // welcome email with the set-password link
    Database.SaveResult sr = Database.insert(nu, opts);
    System.debug(P + '[' + accessSet + '] ' + (sr.isSuccess()
        ? 'User created: ' + username + ' (welcome email sent to ' + userEmail + ')'
        : 'FAILED to create ' + username + ' - ' + sr.getErrors()[0].getMessage()));
}

// ---------- Look up all PSG / PG / role once ----------
Set<String> allPsg = new Set<String>(), allPg = new Set<String>();
for (String k : usernameByAccessSet.keySet()) {
    allPsg.addAll(permissionSetGroups.get(k));
    allPg.addAll(publicGroups.get(k));
}
Map<String, PermissionSetGroup> psgByName = new Map<String, PermissionSetGroup>();
for (PermissionSetGroup g : [SELECT Id, DeveloperName, MasterLabel, Status FROM PermissionSetGroup
                             WHERE MasterLabel IN :allPsg OR DeveloperName IN :allPsg]) {
    psgByName.put(g.MasterLabel.toLowerCase(), g);
    psgByName.put(g.DeveloperName.toLowerCase(), g);
}
Map<String, Id> groupIdByName = new Map<String, Id>();
for (Group g : [SELECT Id, Name, DeveloperName FROM Group WHERE Type = 'Regular' AND (Name IN :allPg OR DeveloperName IN :allPg)]) {
    groupIdByName.put(g.Name.toLowerCase(), g.Id);
    groupIdByName.put(g.DeveloperName.toLowerCase(), g.Id);
}
List<UserRole> roles = [SELECT Id FROM UserRole WHERE DeveloperName = :DEPLOYMENT_ROLE LIMIT 1];

// ---------- Per user ----------
for (String accessSet : usernameByAccessSet.keySet()) {
    String username = usernameByAccessSet.get(accessSet);
    Boolean isDeployment = accessSet == 'DEPLOYMENT_USER';
    List<User> users = [SELECT Id, Username, Profile.Name, UserRoleId FROM User WHERE Username = :username AND IsActive = true];
    if (users.isEmpty()) {
        System.debug(P + '[' + accessSet + '] WARNING - active user not found: ' + username);
        continue;
    }
    User u = users[0];
    String Q = P + '[' + accessSet + '] ';
    System.debug(Q + 'user ' + u.Username);
    System.debug(Q + 'VERIFY profile is System Administrator : ' + (u.Profile.Name == 'System Administrator' ? 'OK' : 'WARNING - ' + u.Profile.Name));

    List<String> psgNames = permissionSetGroups.get(accessSet);
    List<String> pgNames = publicGroups.get(accessSet);

    // Current assignments
    Set<Id> assignedIds = new Set<Id>();
    for (PermissionSetAssignment a : [SELECT PermissionSetGroupId FROM PermissionSetAssignment WHERE AssigneeId = :u.Id AND PermissionSetGroupId != null]) {
        assignedIds.add(a.PermissionSetGroupId);
    }
    Set<Id> memberOf = new Set<Id>();
    for (GroupMember gm : [SELECT GroupId FROM GroupMember WHERE UserOrGroupId = :u.Id]) { memberOf.add(gm.GroupId); }

    // Permission Set Groups
    List<PermissionSetAssignment> toAssign = new List<PermissionSetAssignment>();
    List<String> toAssignNames = new List<String>();
    for (String n : psgNames) {
        PermissionSetGroup g = psgByName.get(n.toLowerCase());
        if (g == null) { System.debug(Q + 'WARNING - permission set group not found: ' + n); continue; }
        if (g.Status != 'Updated') { System.debug(Q + 'WARNING - PSG ' + n + ' status is ' + g.Status + ' (must be Updated) - wait and re-run'); continue; }
        if (!assignedIds.contains(g.Id)) {
            toAssign.add(new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetGroupId = g.Id));
            toAssignNames.add('PSG ' + n);
        }
    }
    // allOrNone = false: one failure (e.g. missing licence) does not stop the others
    Database.SaveResult[] psaResults = Database.insert(toAssign, false);
    for (Integer i = 0; i < psaResults.size(); i++) {
        System.debug(Q + (psaResults[i].isSuccess() ? 'Assigned ' : 'FAILED ') + toAssignNames[i]
            + (psaResults[i].isSuccess() ? '' : ' - ' + psaResults[i].getErrors()[0].getMessage()));
    }

    // Public Groups
    List<GroupMember> toAdd = new List<GroupMember>();
    List<String> toAddNames = new List<String>();
    for (String n : pgNames) {
        Id gId = groupIdByName.get(n.toLowerCase());
        if (gId == null) { System.debug(Q + 'WARNING - public group not found: ' + n); continue; }
        if (!memberOf.contains(gId)) {
            toAdd.add(new GroupMember(GroupId = gId, UserOrGroupId = u.Id));
            toAddNames.add('PG ' + n);
        }
    }
    Database.SaveResult[] gmResults = Database.insert(toAdd, false);
    for (Integer i = 0; i < gmResults.size(); i++) {
        System.debug(Q + (gmResults[i].isSuccess() ? 'Added to ' : 'FAILED ') + toAddNames[i]
            + (gmResults[i].isSuccess() ? '' : ' - ' + gmResults[i].getErrors()[0].getMessage()));
    }

    // Developer role (deployment user only)
    if (isDeployment) {
        if (roles.isEmpty()) {
            System.debug(Q + 'WARNING - role ' + DEPLOYMENT_ROLE + ' not found - deploy Developer.role-meta.xml and re-run');
        } else if (u.UserRoleId != roles[0].Id) {
            update new User(Id = u.Id, UserRoleId = roles[0].Id);
            System.debug(Q + 'Role ' + DEPLOYMENT_ROLE + ' assigned');
        }
    }

    // Verify (fresh read)
    Set<Id> nowAssigned = new Set<Id>();
    for (PermissionSetAssignment a : [SELECT PermissionSetGroupId FROM PermissionSetAssignment WHERE AssigneeId = :u.Id AND PermissionSetGroupId != null]) {
        nowAssigned.add(a.PermissionSetGroupId);
    }
    Set<Id> nowMemberOf = new Set<Id>();
    for (GroupMember gm : [SELECT GroupId FROM GroupMember WHERE UserOrGroupId = :u.Id]) { nowMemberOf.add(gm.GroupId); }
    for (String n : psgNames) {
        PermissionSetGroup g = psgByName.get(n.toLowerCase());
        System.debug(Q + 'VERIFY PSG "' + n + '" : ' + (g != null && nowAssigned.contains(g.Id) ? 'OK' : 'MISSING'));
    }
    for (String n : pgNames) {
        Id gId = groupIdByName.get(n.toLowerCase());
        System.debug(Q + 'VERIFY PG  "' + n + '" : ' + (gId != null && nowMemberOf.contains(gId) ? 'OK' : 'MISSING'));
    }
    if (isDeployment) {
        User after = [SELECT UserRole.DeveloperName FROM User WHERE Id = :u.Id];
        System.debug(Q + 'VERIFY role "' + DEPLOYMENT_ROLE + '" : ' + (after.UserRole?.DeveloperName == DEPLOYMENT_ROLE ? 'OK' : 'MISSING'));
    }
}
