@isTest
private class C501_AppointmentSchedulerControllerTest {

    @testSetup
    static void setupData() {
        Account acct = new Account(Name = 'Test Household');
        insert acct;

        insert new Contact(
            FirstName = 'Test',
            LastName = 'User',
            Birthdate = Date.newInstance(2000, 1, 1),
            AccountId = acct.Id,
            Email = 'testuser@example.com'
        );

        insert new List<Contact>{
            new Contact(
                FirstName = 'Dup1',
                LastName = 'Duplicate',
                Birthdate = Date.newInstance(1999, 2, 2),
                AccountId = acct.Id,
                Email = 'dup1@example.com'
            ),
            new Contact(
                FirstName = 'Dup2',
                LastName = 'Duplicate',
                Birthdate = Date.newInstance(1999, 2, 2),
                AccountId = acct.Id,
                Email = 'dup2@example.com'
            )
        };

        C501_Appointment_Schedule__c sched = new C501_Appointment_Schedule__c(
            Name = 'Test Schedule',
            Scheduled_Start_Date_Time__c = DateTime.now(),
            Scheduled_End_Time__c = DateTime.now().addHours(1).time(),
            Number_Appointments_per_15_min_interval__c = 4,
            Enable__c = false,
            Number_Appointments_per_Month__c = 10
        );
        insert sched;

        // Stable non-Thursday dates for general tests
        Date d1 = nextDateNotThursday(Date.today().addDays(1));
        Date d2 = nextDateNotThursday(d1.addDays(1));
        Date d3 = nextDateNotThursday(d2.addDays(1));

        // Explicit Thursday appointments for Thursday logic tests
        Date thursday = nextIsoWeekday(Date.today(), 4); // ISO Thursday = 4

        insert new List<C501_Appointment__c>{
            makeAppointment('Appointment 1', d1, '09:00 AM', sched.Id),
            makeAppointment('Appointment 2', d2, '10:00 AM', sched.Id),
            makeAppointment('Appointment 3', d3, '11:00 AM', sched.Id),

            makeAppointment('Thursday Senior Morning', thursday, '10:00 AM', sched.Id),
            makeAppointment('Thursday Senior Late Morning', thursday, '11:00 AM', sched.Id),
            makeAppointment('Thursday All Ages 12:15', thursday, '12:15 PM', sched.Id),
            makeAppointment('Thursday All Ages 12:30', thursday, '12:30 PM', sched.Id)
        };
    }

    private static Date nextIsoWeekday(Date startDate, Integer targetIsoWeekday) {
        Date d = startDate;
        while (Integer.valueOf(DateTime.newInstance(d, Time.newInstance(12, 0, 0, 0)).format('u')) != targetIsoWeekday) {
            d = d.addDays(1);
        }
        return d;
    }

    private static Date nextDateNotThursday(Date startDate) {
        Date d = startDate;
        while (Integer.valueOf(DateTime.newInstance(d, Time.newInstance(12, 0, 0, 0)).format('u')) == 4) {
            d = d.addDays(1);
        }
        return d;
    }

    private static C501_Appointment__c makeAppointment(String name, Date apptDate, String timeText, Id scheduleId) {
        Integer hour24 = 9;
        Integer minuteVal = 0;

        if (timeText == '10:00 AM') { hour24 = 10; minuteVal = 0; }
        else if (timeText == '11:00 AM') { hour24 = 11; minuteVal = 0; }
        else if (timeText == '12:15 PM') { hour24 = 12; minuteVal = 15; }
        else if (timeText == '12:30 PM') { hour24 = 12; minuteVal = 30; }

        DateTime availableDt = DateTime.newInstance(apptDate, Time.newInstance(hour24, minuteVal, 0, 0));

        return new C501_Appointment__c(
            Name = name,
            Name_Unique__c = name + '_' + String.valueOf(availableDt.getTime()),
            Available_Time__c = availableDt,
            Date__c = apptDate,
            Time__c = timeText,
            Enable__c = true,
            Maximum_Scheduled_Appointments__c = 5,
            Appointment_Schedule__c = scheduleId
        );
    }

    private static Contact getTestContact() {
        return [
            SELECT Id, FirstName, LastName, Birthdate, AccountId, Email, Name
            FROM Contact
            WHERE LastName = 'User'
            LIMIT 1
        ];
    }

    private static Contact createSeniorContact(String lastName) {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Contact senior = new Contact(
            FirstName = 'Senior',
            LastName = lastName,
            Birthdate = Date.newInstance(1950, 1, 1),
            AccountId = acct.Id,
            Email = lastName.toLowerCase() + '@example.com'
        );
        insert senior;
        return senior;
    }

    private static List<C501_Appointment__c> getTestAppointments() {
        return [
            SELECT Id, Name, Date__c, Time__c, Enable__c, Available_Time__c, Maximum_Scheduled_Appointments__c
            FROM C501_Appointment__c
            ORDER BY Date__c, Available_Time__c, Name
        ];
    }

    private static List<C501_Appointment__c> getNonThursdayAppointments() {
        List<C501_Appointment__c> results = new List<C501_Appointment__c>();
        for (C501_Appointment__c a : [
            SELECT Id, Name, Date__c, Time__c, Enable__c, Available_Time__c, Maximum_Scheduled_Appointments__c
            FROM C501_Appointment__c
            WHERE Date__c >= :Date.today()
            ORDER BY Date__c, Available_Time__c, Name
        ]) {
            Integer isoDow = Integer.valueOf(DateTime.newInstance(a.Date__c, Time.newInstance(12, 0, 0, 0)).format('u'));
            if (isoDow != 4) {
                results.add(a);
            }
        }
        return results;
    }

    private static C501_Appointment__c getThursdayMorningAppointment() {
        return [
            SELECT Id, Name, Date__c, Time__c, Enable__c, Available_Time__c, Maximum_Scheduled_Appointments__c
            FROM C501_Appointment__c
            WHERE Time__c = '10:00 AM'
              AND Name = 'Thursday Senior Morning'
            LIMIT 1
        ];
    }

    private static C501_Appointment__c getThursdayAfternoonAppointment() {
        return [
            SELECT Id, Name, Date__c, Time__c, Enable__c, Available_Time__c, Maximum_Scheduled_Appointments__c
            FROM C501_Appointment__c
            WHERE Time__c = '12:15 PM'
              AND Name = 'Thursday All Ages 12:15'
            LIMIT 1
        ];
    }

    private static List<String> getOptionLabels(List<SelectOption> options) {
        List<String> labels = new List<String>();
        if (options == null) return labels;

        for (SelectOption opt : options) {
            labels.add(opt.getLabel());
        }
        return labels;
    }

    private static C501_AppointmentSchedulerController makeFoundController() {
        Contact con = getTestContact();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact();
        ctrl.searchContact.LastName = con.LastName;
        ctrl.searchContact.Birthdate = con.Birthdate;
        ctrl.findContact();
        return ctrl;
    }

    private static C501_AppointmentSchedulerController makeFoundController(Contact con) {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact();
        ctrl.searchContact.LastName = con.LastName;
        ctrl.searchContact.Birthdate = con.Birthdate;
        ctrl.findContact();
        return ctrl;
    }

    @isTest
    static void testFindContactSuccess() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact();
        ctrl.searchContact.LastName = 'User';
        ctrl.searchContact.Birthdate = Date.newInstance(2000, 1, 1);
        ctrl.findContact();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.contactRec);
        System.assertEquals(3, ctrl.step);
        System.assertEquals('testuser@example.com', ctrl.email);
    }

    @isTest
    static void testFindContactMissingInputs() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.findContact();
        Test.stopTest();

        System.assertEquals(2, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testFindContactFailure() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact();
        ctrl.searchContact.LastName = 'Wrong';
        ctrl.searchContact.Birthdate = Date.newInstance(2000, 1, 1);
        ctrl.findContact();
        Test.stopTest();

        System.assertEquals(null, ctrl.contactRec);
        System.assertEquals(2, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testFindContactDuplicateMatch() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact();
        ctrl.searchContact.LastName = 'Duplicate';
        ctrl.searchContact.Birthdate = Date.newInstance(1999, 2, 2);
        ctrl.findContact();
        Test.stopTest();

        System.assertEquals(null, ctrl.contactRec);
        System.assertEquals(2, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testDuplicateStreetLookup() {
        List<Contact> duplicates = [SELECT Id, FirstName, MailingStreet FROM Contact WHERE LastName = 'Duplicate' ORDER BY FirstName];
        duplicates[0].MailingStreet = '101 Main Street';
        duplicates[1].MailingStreet = '202 Main Street';
        update duplicates;
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact.LastName = 'Duplicate';
        ctrl.searchContact.Birthdate = Date.newInstance(1999, 2, 2);
        ctrl.findContact();
        System.assertEquals(true, ctrl.showStreetAddress);
        System.assertEquals(null, ctrl.contactRec);
        ctrl.streetAddress = 'Unknown address';
        ctrl.findContact();
        System.assertEquals(true, ctrl.showLookupAssistance);
        System.assertEquals(null, ctrl.contactRec);
        ctrl.streetAddress = '  202 MAIN  STREET  ';
        ctrl.findContact();
        System.assertEquals(duplicates[1].Id, ctrl.contactRec.Id);
        System.assertEquals(3, ctrl.step);
        System.assertEquals(false, ctrl.showStreetAddress);
    }

    @isTest
    static void testStreetMatchingRules() {
        System.assertEquals(2, C501_AppointmentSchedulerController.streetScore('15 outlaw rd', '15 Outlaw Road'));
        System.assertEquals(1, C501_AppointmentSchedulerController.streetScore('15 outlw rd', '15 Outlaw Road'));
        System.assertEquals(0, C501_AppointmentSchedulerController.streetScore('15 outlaw rd', '150 Outlaw Road'));
        System.assertEquals(0, C501_AppointmentSchedulerController.streetScore('15 outlaw rd', '215 Outlaw Road'));
        System.assertEquals(0, C501_AppointmentSchedulerController.streetScore('15 main st', '15 Outlaw Road'));
        System.assertEquals(0, C501_AppointmentSchedulerController.streetScore('15 outlaw rd apt 2', '15 Outlaw Road Apt 3'));
        System.assertEquals(2, C501_AppointmentSchedulerController.streetScore('15 outlaw rd apt 2', '15 Outlaw Road #2'));
    }

    @isTest
    static void testOtherStreetAndFuzzyLookup() {
        List<Contact> duplicates = [SELECT Id, FirstName, MailingStreet, OtherStreet FROM Contact WHERE LastName = 'Duplicate' ORDER BY FirstName];
        duplicates[0].MailingStreet = '15 Oak Road';
        duplicates[1].MailingStreet = '150 Outlaw Road';
        duplicates[1].OtherStreet = '15 Outlaw Road';
        update duplicates;
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact.LastName = 'Duplicate';
        ctrl.searchContact.Birthdate = Date.newInstance(1999, 2, 2);
        ctrl.findContact();
        ctrl.streetAddress = '15 Outlw Rd';
        ctrl.findContact();
        System.assertNotEquals(null, ctrl.contactRec);
        System.assertEquals(duplicates[1].Id, ctrl.contactRec.Id);
    }

    @isTest
    static void testDuplicateSameStreetLookup() {
        List<Contact> duplicates = [SELECT Id, MailingStreet FROM Contact WHERE LastName = 'Duplicate'];
        for (Contact rec : duplicates) { rec.MailingStreet = '101 Main Street'; }
        update duplicates;
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact.LastName = 'Duplicate';
        ctrl.searchContact.Birthdate = Date.newInstance(1999, 2, 2);
        ctrl.findFutureAppointments();
        ctrl.streetAddress = '101 Main Street';
        ctrl.findFutureAppointments();
        System.assertEquals(true, ctrl.showLookupAssistance);
        System.assertEquals(null, ctrl.contactRec);
        System.assertEquals(2, ctrl.step);
    }

    @isTest
    static void testLoadDay1Times() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = 'abc';
        ctrl.loadDay1Times();
        Test.stopTest();

        System.assertEquals(ctrl.day1TimeOptions[0].getValue(), ctrl.day1AppointmentId);
        System.assertNotEquals(null, ctrl.day1TimeOptions);
        System.assert(ctrl.day1TimeOptions.size() > 0);
    }

    @isTest
    static void testLoadDay2TimesAndDay3Times() {
        Contact senior = createSeniorContact('Tester');
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.contactRec = senior;
        ctrl.searchContact = new Contact(LastName = senior.LastName, Birthdate = senior.Birthdate);

        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = 'abc';
        ctrl.loadDay2Times();

        ctrl.day3Date = appts[2].Date__c;
        ctrl.day3AppointmentId = 'xyz';
        ctrl.loadDay3Times();
        Test.stopTest();

        System.assertEquals(ctrl.day2TimeOptions[0].getValue(), ctrl.day2AppointmentId);
        System.assertEquals(ctrl.day3TimeOptions[0].getValue(), ctrl.day3AppointmentId);
        System.assert(ctrl.day2TimeOptions.size() > 0);
        System.assert(ctrl.day3TimeOptions.size() > 0);
    }

    @isTest
    static void testScheduleRequiresContact() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(2, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleRequiresDay1() {
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1AppointmentId = null;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals('Day 1 date and time are required.', ApexPages.getMessages()[0].getSummary());
    }

    @isTest
    static void testScheduleDay2MissingFields() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleDay2DuplicateDate() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[0].Date__c;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testSearchLastNameTextGetterSetter() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();

        ctrl.searchContact = null;

        System.assertEquals(null, ctrl.searchLastNameText);
        System.assertNotEquals(null, ctrl.searchContact);

        ctrl.searchLastNameText = 'User';
        System.assertEquals('User', ctrl.searchContact.LastName);
        System.assertEquals('User', ctrl.searchLastNameText);
    }

    @isTest
    static void testSearchBirthDateTextGetterSetter() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();

        ctrl.searchContact = null;

        System.assertEquals(null, ctrl.searchBirthDateText);
        System.assertNotEquals(null, ctrl.searchContact);

        ctrl.searchBirthDateText = '2000-01-01';
        System.assertEquals(Date.newInstance(2000, 1, 1), ctrl.searchContact.Birthdate);
        System.assertEquals('2000-01-01', ctrl.searchBirthDateText);

        // Partial dropdown values should be treated as an incomplete birthdate,
        // not throw a Date.valueOf exception before the action can show its normal error.
        ctrl.searchBirthDateText = '2012-Select month-Select day';
        System.assertEquals(null, ctrl.searchContact.Birthdate);
        System.assertEquals(null, ctrl.searchBirthDateText);
    }

    @isTest
    static void testLoadDay1TimesClearsWhenExistingAppointmentSameDay() {
        Contact con = getTestContact();
        List<C501_Appointment__c> appts = getNonThursdayAppointments();
    
        insert new Appointment_Scheduled_Request__c(
            Create_Appointment__c = true,
            Name = 'Existing Day 1',
            Contact__c = con.Id,
            Account__c = con.AccountId,
            Appointment__c = appts[0].Id,
            Appointment_Date__c = appts[0].Date__c,
            Email__c = con.Email
        );
    
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.day1TimeOptions = new List<SelectOption>{ new SelectOption('x', 'dummy') };
        ctrl.loadDay1Times();
        Test.stopTest();
    
        System.assertEquals(null, ctrl.day1Date);
        System.assertEquals(null, ctrl.day1AppointmentId);
        System.assertNotEquals(null, ctrl.day1TimeOptions);
        System.assertEquals(0, ctrl.day1TimeOptions.size());
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testLoadDay2TimesClearsWhenMonthAlreadyHasThreeAppointments() {
        Contact con = getTestContact();
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Date targetDate = appts[1].Date__c;
        Date month1 = Date.newInstance(targetDate.year(), targetDate.month(), 5);
        Date month2 = Date.newInstance(targetDate.year(), targetDate.month(), 10);
        Date month3 = Date.newInstance(targetDate.year(), targetDate.month(), 15);

        insert new List<Appointment_Scheduled_Request__c>{
            new Appointment_Scheduled_Request__c(
                Create_Appointment__c = true,
                Name = 'Month 1',
                Contact__c = con.Id,
                Account__c = con.AccountId,
                Appointment__c = appts[0].Id,
                Appointment_Id__c = String.valueOf(appts[0].Id),
                Appointment_Date__c = month1,
                Email__c = con.Email
            ),
            new Appointment_Scheduled_Request__c(
                Create_Appointment__c = true,
                Name = 'Month 2',
                Contact__c = con.Id,
                Account__c = con.AccountId,
                Appointment__c = appts[1].Id,
                Appointment_Id__c = String.valueOf(appts[1].Id),
                Appointment_Date__c = month2,
                Email__c = con.Email
            ),
            new Appointment_Scheduled_Request__c(
                Create_Appointment__c = true,
                Name = 'Month 3',
                Contact__c = con.Id,
                Account__c = con.AccountId,
                Appointment__c = appts[2].Id,
                Appointment_Id__c = String.valueOf(appts[2].Id),
                Appointment_Date__c = month3,
                Email__c = con.Email
            )
        };

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day2Date = targetDate;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.day2TimeOptions = new List<SelectOption>{ new SelectOption('x', 'dummy') };
        ctrl.loadDay2Times();
        Test.stopTest();

        System.assertEquals(null, ctrl.day2Date);
        System.assertEquals(null, ctrl.day2AppointmentId);
        System.assertNotEquals(null, ctrl.day2TimeOptions);
        System.assertEquals(0, ctrl.day2TimeOptions.size());
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testLoadDay3TimesLoadsNormallyWhenDateAllowed() {
        Contact senior = createSeniorContact('Allowed');
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.contactRec = senior;
        ctrl.searchContact = new Contact(LastName = senior.LastName, Birthdate = senior.Birthdate);
        ctrl.day3Date = appts[2].Date__c;
        ctrl.loadDay3Times();
        Test.stopTest();

        System.assertEquals(appts[2].Date__c, ctrl.day3Date);
        System.assertEquals(ctrl.day3TimeOptions[0].getValue(), ctrl.day3AppointmentId);
        System.assert(ctrl.day3TimeOptions.size() > 0);
    }

    @isTest
    static void testTryLoadIncomingContactFromUrlId() {
        Contact con = getTestContact();

        Test.setCurrentPage(Page.C501_Appointment_Schedule_Bulk);
        ApexPages.currentPage().getParameters().put('id', con.Id);

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.contactRec);
        System.assertEquals(con.Id, ctrl.contactRec.Id);
        System.assertEquals(con.Email, ctrl.email);
        System.assertEquals(3, ctrl.step);
        System.assertEquals(con.LastName, ctrl.searchContact.LastName);
        System.assertEquals(con.Birthdate, ctrl.searchContact.Birthdate);
    }

    @isTest
    static void testScheduleDay3MissingFields() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.showDay3 = true;
        ctrl.day3Date = appts[2].Date__c;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleDay3DuplicateDate() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.showDay3 = true;
        ctrl.day3Date = appts[1].Date__c;
        ctrl.day3AppointmentId = appts[2].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleDay3WithoutDay2() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay3 = true;
        ctrl.day3Date = appts[2].Date__c;
        ctrl.day3AppointmentId = appts[2].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleRejectsDuplicateAppointmentIds() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = appts[0].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleRejectsDuplicateAppointmentIdsOnDay3() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.showDay3 = true;
        ctrl.day3Date = appts[2].Date__c;
        ctrl.day3AppointmentId = appts[1].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleOneDay() {
        Contact con = getTestContact();
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(4, ctrl.step);

        List<Appointment_Scheduled_Request__c> scheduled = [
            SELECT Id, Contact__c, Account__c, Appointment__c, Appointment_Id__c, Email__c
            FROM Appointment_Scheduled_Request__c
            WHERE Contact__c = :con.Id
        ];
        System.assertEquals(1, scheduled.size());
        System.assertEquals(appts[0].Id, scheduled[0].Appointment_Id__c);
    }

    @isTest
    static void testScheduleThreeDifferentDays() {
        Contact senior = createSeniorContact('Schedule3');
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.contactRec = senior;
        ctrl.searchContact = new Contact(LastName = senior.LastName, Birthdate = senior.Birthdate);
        ctrl.email = senior.Email;
        ctrl.step = 3;

        ctrl.day1Date = appts[0].Date__c;
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.showDay2 = true;
        ctrl.day2Date = appts[1].Date__c;
        ctrl.day2AppointmentId = appts[1].Id;
        ctrl.showDay3 = true;
        ctrl.day3Date = appts[2].Date__c;
        ctrl.day3AppointmentId = appts[2].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(4, ctrl.step);

        List<Appointment_Scheduled_Request__c> scheduled = [
            SELECT Id, Contact__c, Appointment__c, Appointment_Id__c
            FROM Appointment_Scheduled_Request__c
            WHERE Contact__c = :senior.Id
        ];
        System.assertEquals(3, scheduled.size());
    }

    @isTest
    static void testScheduleRejectsAppointmentDateMismatch() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appts[1].Date__c; // wrong date on purpose
        ctrl.day1AppointmentId = appts[0].Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(appts[1].Date__c, ctrl.day1Date);
        System.assertEquals(appts[0].Id, ctrl.day1AppointmentId);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testLoadDay1Times_ThursdayUnder60_HidesMorningSeniorOnly() {
        C501_Appointment__c morning = getThursdayMorningAppointment();
    
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController(); // under 60
        ctrl.day1Date = morning.Date__c;
        ctrl.loadDay1Times();
        Test.stopTest();
    
        System.assertEquals(morning.Date__c, ctrl.day1Date);
        System.assertNotEquals(null, ctrl.day1TimeOptions);
        System.assertEquals(false, ApexPages.hasMessages());
    
        System.assertEquals(false, containsLabelStartingWith(ctrl.day1TimeOptions, '10:00 AM'));
        System.assertEquals(false, containsLabelStartingWith(ctrl.day1TimeOptions, '11:00 AM'));
        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '12:15 PM'));
        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '12:30 PM'));
    }

    @isTest
    static void testLoadDay1Times_ThursdaySenior_ShowsMorningAndAfternoon() {
        Contact senior = createSeniorContact('ThursdaySenior');
        C501_Appointment__c morning = getThursdayMorningAppointment();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController(senior);
        ctrl.day1Date = morning.Date__c;
        ctrl.loadDay1Times();
        Test.stopTest();

        System.assertEquals(morning.Date__c, ctrl.day1Date);
        System.assertNotEquals(null, ctrl.day1TimeOptions);
        System.assertEquals(false, ApexPages.hasMessages());

        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '10:00 AM'));
        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '11:00 AM'));
        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '12:15 PM'));
        System.assertEquals(true, containsLabelStartingWith(ctrl.day1TimeOptions, '12:30 PM'));
    }

    @isTest
    static void testScheduleOneDay_ThursdayAfternoonAllowedForUnder60() {
        Contact con = getTestContact();
        C501_Appointment__c afternoon = getThursdayAfternoonAppointment();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = afternoon.Date__c;
        ctrl.day1AppointmentId = afternoon.Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(4, ctrl.step);

        List<Appointment_Scheduled_Request__c> scheduled = [
            SELECT Id, Contact__c, Appointment__c, Appointment_Id__c, Appointment_Date__c
            FROM Appointment_Scheduled_Request__c
            WHERE Contact__c = :con.Id
              AND Appointment__c = :afternoon.Id
        ];
        System.assertEquals(1, scheduled.size());
        System.assertEquals(afternoon.Date__c, scheduled[0].Appointment_Date__c);
    }

    @isTest
    static void testScheduleRejectsDeletedAppointmentAndClearsDay1() {
        List<C501_Appointment__c> appts = getNonThursdayAppointments();
        Id deletedApptId = appts[0].Id;
        Date deletedDate = appts[0].Date__c;
        delete appts[0];

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = deletedDate;
        ctrl.day1AppointmentId = String.valueOf(deletedApptId);
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testScheduleRejectsFullAppointment() {
        Contact con = getTestContact();

        C501_Appointment__c appt = [
            SELECT Id, Date__c, Maximum_Scheduled_Appointments__c
            FROM C501_Appointment__c
            WHERE Name = 'Appointment 1'
            LIMIT 1
        ];

        Integer maxAppts = Integer.valueOf(appt.Maximum_Scheduled_Appointments__c);

        List<Appointment_Scheduled_Request__c> requests = new List<Appointment_Scheduled_Request__c>();
        for (Integer i = 0; i < maxAppts; i++) {
            requests.add(new Appointment_Scheduled_Request__c(
                Create_Appointment__c = true,
                Name = 'Existing Request ' + i,
                Contact__c = con.Id,
                Account__c = con.AccountId,
                Appointment__c = appt.Id,
                Appointment_Date__c = appt.Date__c,
                Email__c = 'existing' + i + '@example.com'
            ));
        }
        insert requests;

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.day1Date = appt.Date__c;
        ctrl.day1AppointmentId = appt.Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(true, ApexPages.hasMessages());
    }

    @isTest
    static void testToggleDay2ClearsDay2AndDay3() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.showDay2 = false;
        ctrl.showDay3 = true;
        ctrl.day2Date = Date.today().addDays(2);
        ctrl.day3Date = Date.today().addDays(3);
        ctrl.day2AppointmentId = 'a';
        ctrl.day3AppointmentId = 'b';
        ctrl.toggleDay2();

        System.assertEquals(false, ctrl.showDay3);
        System.assertEquals(null, ctrl.day2Date);
        System.assertEquals(null, ctrl.day3Date);
        System.assertEquals(null, ctrl.day2AppointmentId);
        System.assertEquals(null, ctrl.day3AppointmentId);
    }

    @isTest
    static void testToggleDay3ClearsDay3() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.showDay3 = false;
        ctrl.day3Date = Date.today().addDays(3);
        ctrl.day3AppointmentId = 'b';
        ctrl.toggleDay3();

        System.assertEquals(null, ctrl.day3Date);
        System.assertEquals(null, ctrl.day3AppointmentId);
    }

    @isTest
    static void testGoBackAndStepFlags() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();

        System.assertEquals(true, ctrl.getIsStep1());
        System.assertEquals(false, ctrl.getIsStep2());
        System.assertEquals(false, ctrl.getIsStep3());
        System.assertEquals(false, ctrl.getIsStep4());

        ctrl.startLookup();
        System.assertEquals(2, ctrl.step);
        System.assertEquals(false, ctrl.getIsStep1());
        System.assertEquals(true, ctrl.getIsStep2());
        System.assertEquals(false, ctrl.getIsStep3());
        System.assertEquals(false, ctrl.getIsStep4());

        ctrl.goBack();
        System.assertEquals(1, ctrl.step);

        ctrl.step = 3;
        System.assertEquals(false, ctrl.getIsStep1());
        System.assertEquals(false, ctrl.getIsStep2());
        System.assertEquals(true, ctrl.getIsStep3());
        System.assertEquals(false, ctrl.getIsStep4());

        ctrl.step = 4;
        System.assertEquals(false, ctrl.getIsStep1());
        System.assertEquals(false, ctrl.getIsStep2());
        System.assertEquals(false, ctrl.getIsStep3());
        System.assertEquals(true, ctrl.getIsStep4());
    }

    @isTest
    static void testAvailableAppointmentDateKeysJson() {
        Contact con = getTestContact();
        List<C501_Appointment__c> nonThursday = getNonThursdayAppointments();
        C501_Appointment__c thursdayAfternoon = getThursdayAfternoonAppointment();

        Test.startTest();

        // Exercise the searchContact birthdate path used before a Contact has been loaded.
        C501_AppointmentSchedulerController searchCtrl = new C501_AppointmentSchedulerController();
        searchCtrl.searchContact = new Contact(Birthdate = con.Birthdate);
        String searchJson = searchCtrl.getAvailableAppointmentDateKeysJson();
        System.assertNotEquals(null, searchJson);
        System.assert(searchJson.contains(String.valueOf(nonThursday[0].Date__c)));
        System.assert(searchJson.contains(String.valueOf(thursdayAfternoon.Date__c)));

        // Exercise the contactRec/senior path as well.
        Contact senior = createSeniorContact('CalendarSenior');
        C501_AppointmentSchedulerController seniorCtrl = new C501_AppointmentSchedulerController();
        seniorCtrl.contactRec = senior;
        String seniorJson = seniorCtrl.getAvailableAppointmentDateKeysJson();
        System.assertNotEquals(null, seniorJson);
        System.assert(seniorJson.contains(String.valueOf(getThursdayMorningAppointment().Date__c)));

        // Also cover the no-contact path; availability still returns valid JSON.
        C501_AppointmentSchedulerController noContactCtrl = new C501_AppointmentSchedulerController();
        String noContactJson = noContactCtrl.getAvailableAppointmentDateKeysJson();
        System.assert(noContactJson.startsWith('['));
        System.assert(noContactJson.endsWith(']'));

        Test.stopTest();
    }

    @isTest
    static void testTodayIsoFormat() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        String iso = ctrl.getTodayIso();

        System.assertEquals(10, iso.length());
        System.assertEquals('-', iso.substring(4, 5));
        System.assertEquals('-', iso.substring(7, 8));
    }

    private static Boolean containsLabelStartingWith(List<SelectOption> options, String prefix) {
        if (options == null) return false;
    
        for (SelectOption opt : options) {
            if (opt != null && opt.getLabel() != null && opt.getLabel().startsWith(prefix)) {
                return true;
            }
        }
        return false;
    }    


    @isTest
    static void testFindFutureAppointmentsAndCancel() {
        Contact con = getTestContact();
        C501_Appointment__c appt = getNonThursdayAppointments()[0];

        C501_Appointment_Scheduled__c scheduled = new C501_Appointment_Scheduled__c(
            Name = 'Manage Scheduled',
            Canceled__c = false,
            C501_Appointment__c = appt.Id,
            C501_Contact__c = con.Id,
            Contact_Id__c = con.Id,
            Email__c = con.Email
        );
        insert scheduled;

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact(LastName = con.LastName, Birthdate = con.Birthdate);
        ctrl.findFutureAppointments();
        System.assertEquals(5, ctrl.step);
        System.assertEquals(1, ctrl.futureAppointments.size());

        // Create the matching request only after verifying the future list. In this org,
        // request automation can create its own C501_Appointment_Scheduled__c record,
        // which would otherwise make this unit test see two future appointments.
        Appointment_Scheduled_Request__c req = new Appointment_Scheduled_Request__c(
            Create_Appointment__c = true,
            Name = 'Manage Request',
            Contact__c = con.Id,
            Account__c = con.AccountId,
            Appointment__c = appt.Id,
            Appointment_Date__c = appt.Date__c,
            Email__c = con.Email
        );
        insert req;

        ApexPages.currentPage().getParameters().put('appointmentId', String.valueOf(scheduled.Id));
        ctrl.cancelAppointment();
        Test.stopTest();

        System.assertEquals(true, [SELECT Canceled__c FROM C501_Appointment_Scheduled__c WHERE Id = :scheduled.Id].Canceled__c);
        System.assertEquals(false, [SELECT Create_Appointment__c FROM Appointment_Scheduled_Request__c WHERE Id = :req.Id].Create_Appointment__c);
    }

    @isTest
    static void testModifyAppointmentLoadsCurrentSelection() {
        Contact con = getTestContact();
        C501_Appointment__c appt = getNonThursdayAppointments()[0];

        Appointment_Scheduled_Request__c req = new Appointment_Scheduled_Request__c(
            Create_Appointment__c = true,
            Name = 'Modify Request',
            Contact__c = con.Id,
            Account__c = con.AccountId,
            Appointment__c = appt.Id,
            Appointment_Date__c = appt.Date__c,
            Email__c = con.Email
        );
        insert req;

        C501_Appointment_Scheduled__c scheduled = new C501_Appointment_Scheduled__c(
            Name = 'Modify Scheduled',
            Canceled__c = false,
            C501_Appointment__c = appt.Id,
            C501_Contact__c = con.Id,
            Contact_Id__c = con.Id,
            Email__c = con.Email
        );
        insert scheduled;

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeFoundController();
        ctrl.selectedScheduledId = scheduled.Id;
        ctrl.modifyAppointment();
        Test.stopTest();

        System.assertEquals(3, ctrl.step);
        System.assertEquals(scheduled.Id, ctrl.editingScheduledId);
        System.assertEquals(req.Id, ctrl.editingRequestId);
        System.assertEquals(appt.Date__c, ctrl.day1Date);
        System.assertEquals(appt.Id, (Id)ctrl.day1AppointmentId);
        System.assertEquals(true, ctrl.getIsEditingAppointment());
    }
    @isTest
    static void testDirectModifyModeLoadsFutureAppointments() {
        Contact con = getTestContact();
        C501_Appointment__c appt = getNonThursdayAppointments()[0];

        insert new C501_Appointment_Scheduled__c(
            Name = 'Direct Modify Scheduled',
            Canceled__c = false,
            C501_Appointment__c = appt.Id,
            C501_Contact__c = con.Id,
            Contact_Id__c = con.Id,
            Email__c = con.Email
        );

        Test.setCurrentPage(Page.C501_Appointment_Schedule);
        ApexPages.currentPage().getParameters().put('id', String.valueOf(con.Id));
        ApexPages.currentPage().getParameters().put('mode', 'modify');

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        Test.stopTest();

        System.assertEquals(con.Id, ctrl.contactRec.Id);
        System.assertEquals(5, ctrl.step);
        System.assertEquals(1, ctrl.futureAppointments.size());
    }

    @isTest
    static void testFindFutureAppointmentsAllowedForAnyContact() {
        Contact con = getTestContact();

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact(LastName = con.LastName, Birthdate = con.Birthdate);
        ctrl.findFutureAppointments();
        Test.stopTest();

        System.assertEquals(5, ctrl.step);
        System.assertEquals(0, ctrl.futureAppointments.size());
    }

    private static C501_Appointment_Scheduled__c makePastScheduled(Contact con, Boolean canceled) {
        Date pastDate = Date.today().addDays(-1);
        while (Integer.valueOf(DateTime.newInstance(pastDate, Time.newInstance(12, 0, 0, 0)).format('u')) == 4) {
            pastDate = pastDate.addDays(-1);
        }
        return makePastScheduledOnDate(con, canceled, pastDate);
    }

    private static C501_Appointment_Scheduled__c makePastScheduledOnDate(Contact con, Boolean canceled, Date pastDate) {
        Id scheduleId = [SELECT Id FROM C501_Appointment_Schedule__c LIMIT 1].Id;
        C501_Appointment__c appt = makeAppointment(
            canceled ? 'Past Canceled Slot' : 'Past Active Slot', pastDate, '09:00 AM', scheduleId
        );
        insert appt;
        C501_Appointment_Scheduled__c scheduled = new C501_Appointment_Scheduled__c(
            Name = canceled ? 'Past Canceled' : 'Past Active',
            Canceled__c = canceled,
            C501_Appointment__c = appt.Id,
            C501_Contact__c = con.Id,
            Contact_Id__c = con.Id,
            Email__c = con.Email
        );
        insert scheduled;
        return scheduled;
    }

    private static C501_AppointmentSchedulerController makeSalesforceModifyController(Contact con) {
        Test.setCurrentPage(Page.C501_Appointment_Schedule);
        ApexPages.currentPage().getParameters().put('id', String.valueOf(con.Id));
        ApexPages.currentPage().getParameters().put('mode', 'modify');
        return new C501_AppointmentSchedulerController();
    }

    @isTest
    static void testSalesforceCanModifyAndCancelPastAppointment() {
        Contact con = getTestContact();
        C501_Appointment_Scheduled__c past = makePastScheduled(con, false);
        makePastScheduled(con, true);

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeSalesforceModifyController(con);
        System.assertEquals(true, ctrl.getIncludePastAppointments());
        System.assertEquals(5, ctrl.step);
        System.assertEquals(0, ctrl.futureAppointments.size());
        System.assertEquals(1, ctrl.pastAppointments.size(), 'Cancelled past appointments are excluded.');
        System.assertEquals(past.Id, ctrl.pastAppointments[0].scheduledId);
        ctrl.selectedScheduledId = past.Id;
        ctrl.modifyAppointment();
        System.assertEquals(3, ctrl.step);
        System.assertEquals(past.Id, ctrl.editingScheduledId, 'Past appointment can enter the modification form.');
        System.assertEquals(ctrl.pastAppointments[0].appointmentDate, ctrl.day1Date);

        ctrl.cancelAppointment();
        System.assertEquals(5, ctrl.step);
        System.assertEquals(0, ctrl.pastAppointments.size(), 'Cancelled appointment disappears after refresh.');
        Test.stopTest();
        System.assertEquals(true, [SELECT Canceled__c FROM C501_Appointment_Scheduled__c WHERE Id = :past.Id].Canceled__c);
    }

    @isTest
    static void testLookupWithoutIncomingIdCannotManagePastAppointment() {
        Contact con = getTestContact();
        C501_Appointment_Scheduled__c past = makePastScheduled(con, false);
        Test.setCurrentPage(Page.C501_Appointment_Schedule);

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.startLookup();
        ctrl.searchContact = new Contact(LastName = con.LastName, Birthdate = con.Birthdate);
        ctrl.findFutureAppointments();
        System.assertEquals(false, ctrl.getIncludePastAppointments());
        System.assertEquals(0, ctrl.futureAppointments.size());
        System.assertEquals(0, ctrl.pastAppointments.size());
        ctrl.selectedScheduledId = past.Id;
        ctrl.modifyAppointment();
        System.assertEquals(null, ctrl.editingScheduledId);
        ctrl.cancelAppointment();
        Test.stopTest();
        System.assertEquals(false, [SELECT Canceled__c FROM C501_Appointment_Scheduled__c WHERE Id = :past.Id].Canceled__c);
    }

    @isTest
    static void testSalesforcePastManagementExcludesCanceledAndOtherContacts() {
        Contact con = getTestContact();
        C501_Appointment_Scheduled__c canceled = makePastScheduled(con, true);
        Contact other = [SELECT Id, Email FROM Contact WHERE LastName = 'Duplicate' LIMIT 1];
        C501_Appointment_Scheduled__c unrelated = makePastScheduled(other, false);

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeSalesforceModifyController(con);
        System.assertEquals(0, ctrl.futureAppointments.size());
        ctrl.selectedScheduledId = canceled.Id;
        ctrl.modifyAppointment();
        System.assertEquals(null, ctrl.editingScheduledId);
        ctrl.selectedScheduledId = unrelated.Id;
        ctrl.cancelAppointment();
        // Even a later lookup of another contact must not inherit the incoming contact's scope.
        ctrl.contactRec = other;
        System.assertEquals(false, ctrl.getIncludePastAppointments());
        Test.stopTest();
        System.assertEquals(false, [SELECT Canceled__c FROM C501_Appointment_Scheduled__c WHERE Id = :unrelated.Id].Canceled__c);
    }

    @isTest
    static void testSalesforceReschedulesPastAppointmentToFutureDate() {
        Contact con = getTestContact();
        C501_Appointment_Scheduled__c past = makePastScheduled(con, false);
        C501_Appointment__c replacement = getNonThursdayAppointments()[0];
        System.assert(replacement.Date__c > Date.today(), 'Replacement must use a future appointment.');

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeSalesforceModifyController(con);
        ctrl.selectedScheduledId = past.Id;
        ctrl.modifyAppointment();
        ctrl.day1Date = replacement.Date__c;
        ctrl.loadDay1Times();
        ctrl.day1AppointmentId = replacement.Id;
        ctrl.schedule();
        Test.stopTest();

        System.assertEquals(4, ctrl.step, 'Replacement reaches the confirmation screen.');
        System.assertEquals(0, [SELECT COUNT() FROM C501_Appointment_Scheduled__c WHERE Id = :past.Id]);
        System.assertEquals(1, [
            SELECT COUNT() FROM Appointment_Scheduled_Request__c
            WHERE Contact__c = :con.Id AND Appointment__c = :replacement.Id
              AND Appointment_Date__c = :replacement.Date__c AND Create_Appointment__c = true
        ]);
    }

    @isTest
    static void testSeparateSectionsExcludeCanceledAppointments() {
        Contact con = getTestContact();
        C501_Appointment_Scheduled__c past = makePastScheduled(con, false);
        makePastScheduled(con, true);
        C501_Appointment__c futureSlot = getNonThursdayAppointments()[0];
        System.assert(futureSlot.Date__c >= Date.today(), 'Future-section fixture must not use a past slot.');
        C501_Appointment_Scheduled__c future = new C501_Appointment_Scheduled__c(
            Name = 'Future Active', Canceled__c = false,
            C501_Appointment__c = futureSlot.Id, C501_Contact__c = con.Id,
            Contact_Id__c = con.Id, Email__c = con.Email
        );
        insert future;
        insert new C501_Appointment_Scheduled__c(
            Name = 'Future Canceled', Canceled__c = true,
            C501_Appointment__c = futureSlot.Id, C501_Contact__c = con.Id,
            Contact_Id__c = con.Id, Email__c = con.Email
        );

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeSalesforceModifyController(con);
        System.assertEquals(1, ctrl.futureAppointments.size());
        System.assertEquals(future.Id, ctrl.futureAppointments[0].scheduledId);
        System.assertEquals(1, ctrl.pastAppointments.size());
        System.assertEquals(past.Id, ctrl.pastAppointments[0].scheduledId);
        Test.stopTest();
    }


    @isTest
    static void testPastAppointmentsCalendarMonthWindow() {
        Contact con = getTestContact();
        Date cutoff = Date.today().toStartOfMonth().addMonths(-1);
        C501_Appointment_Scheduled__c older = makePastScheduledOnDate(con, false, cutoff.addDays(-1));
        C501_Appointment_Scheduled__c boundary = makePastScheduledOnDate(con, false, cutoff);
        C501_Appointment_Scheduled__c recent = makePastScheduled(con, false);
        Test.startTest();
        C501_AppointmentSchedulerController ctrl = makeSalesforceModifyController(con);
        Set<Id> visibleIds = new Set<Id>();
        for (C501_AppointmentSchedulerController.FutureAppointmentRow row : ctrl.pastAppointments) {
            visibleIds.add(row.scheduledId);
        }
        System.assertEquals(new Set<Id>{boundary.Id, recent.Id}, visibleIds,
            'Only past appointments in this month or last month should appear.');
        ctrl.selectedScheduledId = older.Id;
        ctrl.modifyAppointment();
        System.assertEquals(null, ctrl.editingScheduledId, 'Older appointments are outside the management window.');
        Test.stopTest();
    }

    // Verify staff scheduling initializes today's options without a date-change postback.
    @isTest
    static void testStaffInitialLoadPopulatesTodayTimes() {
        C501_Appointment_Schedule__c schedule = [
            SELECT Id FROM C501_Appointment_Schedule__c LIMIT 1
        ];
        C501_Appointment__c todaySlot = makeAppointment(
            'Initial Load Today', Date.today(), '09:00 AM', schedule.Id
        );
        insert todaySlot;

        Contact con = getTestContact();
        Test.setCurrentPage(Page.C501_Appointment_Schedule);
        ApexPages.currentPage().getParameters().put('id', String.valueOf(con.Id));

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        Test.stopTest();

        System.assertEquals(Date.today(), ctrl.day1Date);
        Boolean found = false;
        for (SelectOption option : ctrl.day1TimeOptions) {
            if (option.getValue() == String.valueOf(todaySlot.Id)) found = true;
        }
        System.assert(found, 'Staff initial load should populate today appointment times.');
    }

    // Exercise the no-slot branch when staff open the scheduling page.
    @isTest
    static void testStaffInitialLoadWithoutEnabledTodaySlot() {
        List<C501_Appointment__c> todaySlots = [
            SELECT Id, Enable__c FROM C501_Appointment__c
            WHERE Date__c = :Date.today() AND Enable__c = true
        ];
        for (C501_Appointment__c slot : todaySlots) {
            slot.Enable__c = false;
        }
        if (!todaySlots.isEmpty()) update todaySlots;

        Contact con = getTestContact();
        Test.setCurrentPage(Page.C501_Appointment_Schedule);
        ApexPages.currentPage().getParameters().put('id', String.valueOf(con.Id));

        Test.startTest();
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        Test.stopTest();

        System.assertEquals(Date.today(), ctrl.day1Date);
        System.assertNotEquals(null, ctrl.day1TimeOptions);
        System.assertEquals(0, ctrl.day1TimeOptions.size());
    }

    // Cover empty-date branches on all three appointment dropdowns.
    @isTest
    static void testTimeDropdownsWithNullDates() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.day1Date = null;
        ctrl.day2Date = null;
        ctrl.day3Date = null;
        Test.startTest();
        ctrl.loadDay1Times();
        ctrl.loadDay2Times();
        ctrl.loadDay3Times();
        Test.stopTest();
        System.assertEquals(0, ctrl.day1TimeOptions.size());
        System.assertEquals(0, ctrl.day2TimeOptions.size());
        System.assertEquals(0, ctrl.day3TimeOptions.size());
    }

    // Disabled appointments must never be offered as booking choices.
    @isTest
    static void testDisabledSlotNotOffered() {
        C501_Appointment__c appt = getNonThursdayAppointments()[0];
        appt.Enable__c = false;
        update appt;
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.day1Date = appt.Date__c;
        Test.startTest();
        ctrl.loadDay1Times();
        Test.stopTest();
        for (SelectOption opt : ctrl.day1TimeOptions) {
            System.assertNotEquals(String.valueOf(appt.Id), opt.getValue());
        }
    }

    // Verify the optional second/third day controls clear stale values.
    @isTest
    static void testToggleDaysClearsStaleSelections() {
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.showDay2 = true;
        ctrl.showDay3 = true;
        ctrl.day2Date = Date.today().addDays(2);
        ctrl.day3Date = Date.today().addDays(3);
        ctrl.day2AppointmentId = 'stale2';
        ctrl.day3AppointmentId = 'stale3';
        Test.startTest();
        ctrl.showDay2 = false;
        ctrl.toggleDay2();
        Test.stopTest();
        System.assertEquals(null, ctrl.day2AppointmentId);
        System.assertEquals(null, ctrl.day3AppointmentId);
    }

    @isTest
    static void testOfficeAvailabilityPreferenceAndFallback() {
        Date d = nextDateNotThursday(Date.today().addDays(20));
        Id scheduleId = [SELECT Id FROM C501_Appointment_Schedule__c LIMIT 1].Id;
        C501_Appointment__c first = makeAppointment('Online Only', d, '09:00 AM', scheduleId);
        first.Online_Reserved_Capacity__c = 5;
        C501_Appointment__c second = makeAppointment('Mixed', d, '10:00 AM', scheduleId);
        second.Online_Reserved_Capacity__c = 2;
        C501_Appointment__c third = makeAppointment('Office Only', d, '11:00 AM', scheduleId);
        third.Online_Reserved_Capacity__c = 0;
        insert new List<C501_Appointment__c>{first, second, third};
        // Reapply explicit capacities after insert-time automation.
        update new List<C501_Appointment__c>{
            new C501_Appointment__c(Id=first.Id, Maximum_Scheduled_Appointments__c=5, Online_Reserved_Capacity__c=5),
            new C501_Appointment__c(Id=second.Id, Maximum_Scheduled_Appointments__c=5, Online_Reserved_Capacity__c=2),
            new C501_Appointment__c(Id=third.Id, Maximum_Scheduled_Appointments__c=5, Online_Reserved_Capacity__c=0)
        };
        Set<Id> slotIds = new Set<Id>{first.Id, second.Id, third.Id};
        Map<Id, C501_Appointment__c> stored = new Map<Id, C501_Appointment__c>([
            SELECT Id, Name, Time__c, Maximum_Scheduled_Appointments__c, Online_Reserved_Capacity__c
            FROM C501_Appointment__c WHERE Id IN :slotIds
        ]);
        C501_AppointmentSchedulerController ctrl = new C501_AppointmentSchedulerController();
        ctrl.day1Date = d;
        ctrl.loadDay1Times();
        System.assertEquals(3, ctrl.day1TimeOptions.size());
        List<Id> expectedIds = new List<Id>{first.Id, second.Id, third.Id};
        List<String> expectedSuffixes = new List<String>{' - 0 Office Available (5 Online Available)', ' - 3 Office Available (2 Online Available)', ' - 5 Office Available'};
        for (Integer i = 0; i < expectedIds.size(); i++) {
            C501_Appointment__c row = stored.get(expectedIds[i]);
            System.assertEquals(String.valueOf(row.Id), ctrl.day1TimeOptions[i].getValue(), 'Unexpected slot order');
            String timeLabel = String.isBlank(row.Time__c) ? row.Name : row.Time__c;
            System.assertEquals(timeLabel + expectedSuffixes[i], ctrl.day1TimeOptions[i].getLabel(),
                'Slot ' + row.Id + ': stored capacity=' + row.Maximum_Scheduled_Appointments__c + ', reserved=' + row.Online_Reserved_Capacity__c);
        }
        System.assertEquals(String.valueOf(second.Id), ctrl.day1AppointmentId);
        update new List<C501_Appointment__c>{
            new C501_Appointment__c(Id=second.Id, Online_Reserved_Capacity__c=5),
            new C501_Appointment__c(Id=third.Id, Online_Reserved_Capacity__c=5)
        };
        ctrl.loadDay1Times();
        System.assertEquals(String.valueOf(first.Id), ctrl.day1AppointmentId);
    }
}
