// EHIS-5792 - Assign "PHOCS Services Guest User PSG" to the phocsservices Site Guest User,
//             then verify the PSG assignment and the site member profiles.
// Run   : sf apex run --file "scripts/apex/EHIS-5792-AssignGuestUserPSG.apex" --target-org <target-org>
// Pre   : PSG PHOCSServicesGuestUserPSG deployed; site member profiles added (manual step).
// Re-runnable: skips the assignment if the PSG is already assigned.
// Result lines: "OK" = as expected, "MISSING"/"WARNING" = needs action.

String guestUserName = 'phocsservices Site Guest User';
String psgDevName    = 'PHOCSServicesGuestUserPSG';
// Site (Network) name -> expected member profiles
Map<String, List<String>> expectedMembers = new Map<String, List<String>>{
    'phocsservices' => new List<String>{ 'System Administrator' },
    'phocsportal'   => new List<String>{ 'Customer Community Operator', 'System Administrator' }
};

// ---------- 1. Assign PSG to Guest user ----------
List<User> users = [SELECT Id FROM User WHERE Name = :guestUserName LIMIT 1];
List<PermissionSetGroup> psgs = [SELECT Id, Status FROM PermissionSetGroup WHERE DeveloperName = :psgDevName LIMIT 1];

if (users.isEmpty()) {
    System.debug('EHIS-5792 | WARNING - user not found: ' + guestUserName);
} else if (psgs.isEmpty()) {
    System.debug('EHIS-5792 | WARNING - PSG not found (deployed?): ' + psgDevName);
} else if (psgs[0].Status != 'Updated') {
    System.debug('EHIS-5792 | WARNING - PSG status is ' + psgs[0].Status + ' (must be Updated) - wait and re-run');
} else if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId = :users[0].Id AND PermissionSetGroupId = :psgs[0].Id] > 0) {
    System.debug('EHIS-5792 | PSG already assigned - skipped');
} else {
    insert new PermissionSetAssignment(AssigneeId = users[0].Id, PermissionSetGroupId = psgs[0].Id);
    System.debug('EHIS-5792 | PSG assigned to ' + guestUserName);
}

// ---------- 2. Verify PSG assignment ----------
Integer psgCount = (users.isEmpty() || psgs.isEmpty()) ? 0 : [
    SELECT COUNT() FROM PermissionSetAssignment
    WHERE AssigneeId = :users[0].Id AND PermissionSetGroupId = :psgs[0].Id
];
System.debug('EHIS-5792 | VERIFY PSG on Guest user : ' + (psgCount > 0 ? 'OK' : 'MISSING'));

// ---------- 3. Verify site member profiles ----------
Map<Id, String> siteById = new Map<Id, String>();
for (Network n : [SELECT Id, Name FROM Network WHERE Name IN :expectedMembers.keySet()]) {
    siteById.put(n.Id, n.Name);
}
for (String site : expectedMembers.keySet()) {
    if (!siteById.values().contains(site)) { System.debug('EHIS-5792 | WARNING - site not found: ' + site); }
}

// Member ParentIds per site, then resolve profile names (00e = Profile)
Map<String, Set<Id>> memberIdsBySite = new Map<String, Set<Id>>();
Set<Id> allParentIds = new Set<Id>();
for (NetworkMemberGroup m : [SELECT NetworkId, ParentId FROM NetworkMemberGroup WHERE NetworkId IN :siteById.keySet()]) {
    String site = siteById.get(m.NetworkId);
    if (!memberIdsBySite.containsKey(site)) { memberIdsBySite.put(site, new Set<Id>()); }
    memberIdsBySite.get(site).add(m.ParentId);
    allParentIds.add(m.ParentId);
}
Map<Id, String> profileNameById = new Map<Id, String>();
for (Profile p : [SELECT Id, Name FROM Profile WHERE Id IN :allParentIds]) {
    profileNameById.put(p.Id, p.Name);
}

for (String site : siteById.values()) {
    Set<String> actual = new Set<String>();
    if (memberIdsBySite.containsKey(site)) {
        for (Id pid : memberIdsBySite.get(site)) {
            if (profileNameById.containsKey(pid)) { actual.add(profileNameById.get(pid).toLowerCase()); }
        }
    }
    for (String expected : expectedMembers.get(site)) {
        System.debug('EHIS-5792 | VERIFY ' + site + ' member profile "' + expected + '" : '
            + (actual.contains(expected.toLowerCase()) ? 'OK' : 'MISSING'));
    }
}
