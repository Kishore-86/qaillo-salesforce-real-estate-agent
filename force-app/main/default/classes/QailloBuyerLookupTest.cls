@IsTest
private class QailloBuyerLookupTest {
    @IsTest
    static void testBuyerNameExactCaseInsensitivePartialAndDuplicates() {
        Buyer_Profile__c bpArjun = QailloTestDataFactory.createBuyerProfile(
            'Arjun Kumar', 3500000, 6000000, 'Chennai', 'Sholinganallur', 'Apartment', 2, 'Near Schools'
        );
        Buyer_Profile__c bpKarthik = QailloTestDataFactory.createBuyerProfile(
            'Karthik Raj', 4000000, 6500000, 'Chennai', 'Navalur', 'Apartment', 2, 'Parking'
        );
        Buyer_Profile__c bpDup1 = QailloTestDataFactory.createBuyerProfile(
            'Priya Raman', 6500000, 10000000, 'Chennai', 'Velachery', 'Apartment', 3, 'Lift'
        );
        Buyer_Profile__c bpDup2 = QailloTestDataFactory.createBuyerProfile(
            'Priya Raman', 7000000, 9500000, 'Chennai', 'Adyar', 'Apartment', 3, 'Lift'
        );

        QailloFindBuyerProfileAction.Request exactArjun = new QailloFindBuyerProfileAction.Request();
        exactArjun.buyerName = 'Arjun Kumar';

        QailloFindBuyerProfileAction.Request exactKarthik = new QailloFindBuyerProfileAction.Request();
        exactKarthik.buyerName = 'Karthik Raj';

        QailloFindBuyerProfileAction.Request lowerArjun = new QailloFindBuyerProfileAction.Request();
        lowerArjun.buyerName = 'arjun kumar';

        QailloFindBuyerProfileAction.Request partialArjun = new QailloFindBuyerProfileAction.Request();
        partialArjun.buyerName = 'Arjun';

        QailloFindBuyerProfileAction.Request notFound = new QailloFindBuyerProfileAction.Request();
        notFound.buyerName = 'Nonexistent Buyer';

        QailloFindBuyerProfileAction.Request dupPriya = new QailloFindBuyerProfileAction.Request();
        dupPriya.buyerName = 'Priya Raman';

        QailloFindBuyerProfileAction.Request byPhone = new QailloFindBuyerProfileAction.Request();
        byPhone.phone = bpArjun.Phone__c;

        QailloFindBuyerProfileAction.Request byEmail = new QailloFindBuyerProfileAction.Request();
        byEmail.email = bpKarthik.Email__c;

        QailloFindBuyerProfileAction.Request byBpId = new QailloFindBuyerProfileAction.Request();
        byBpId.buyerId = String.valueOf(bpKarthik.Id);

        QailloFindBuyerProfileAction.Request listActive = new QailloFindBuyerProfileAction.Request();
        listActive.listActiveBuyers = true;

        Test.startTest();
        List<QailloFindBuyerProfileAction.Response> res = QailloFindBuyerProfileAction.findBuyerProfile(
            new List<QailloFindBuyerProfileAction.Request>{
                exactArjun, exactKarthik, lowerArjun, partialArjun, notFound, dupPriya, byPhone, byEmail, byBpId, listActive
            }
        );

        System.assertEquals(true, res[0].buyerFound);
        System.assertEquals(String.valueOf(bpArjun.Id), res[0].buyerProfileId);

        System.assertEquals(true, res[1].buyerFound);
        System.assertEquals(String.valueOf(bpKarthik.Id), res[1].buyerProfileId);

        System.assertEquals(true, res[2].buyerFound);
        System.assertEquals(String.valueOf(bpArjun.Id), res[2].buyerProfileId);

        // Partial candidate discovery: never silently select
        System.assertEquals(true, res[3].success);
        System.assertEquals(false, res[3].buyerFound);
        System.assert(res[3].buyerDetails.contains('Arjun Kumar'));

        // Not found
        System.assertEquals(true, res[4].success);
        System.assertEquals(false, res[4].buyerFound);

        // Duplicate exact-name candidates
        System.assertEquals(true, res[5].success);
        System.assertEquals(false, res[5].buyerFound);
        System.assert(res[5].message.contains('Multiple buyer profiles'));

        // Existing phone, email, Salesforce ID, and listActiveBuyers lookups
        System.assertEquals(true, res[6].buyerFound);
        System.assertEquals(true, res[7].buyerFound);
        System.assertEquals(true, res[8].buyerFound);
        System.assertEquals(true, res[9].success);
        System.assertEquals(true, res[9].buyerFound);
        System.assert(res[9].buyerDetails.contains('Arjun Kumar'));
        System.assert(res[9].buyerDetails.contains('Karthik Raj'));

        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User noAccessUser = new User(
            FirstName = 'Buyer', LastName = 'NoAccess', Email = 'buyernoacc@qaillotest.example.com',
            Username = 'buyernoacc.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'bnoacc', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(noAccessUser) {
            QailloFindBuyerProfileAction.Request secReq = new QailloFindBuyerProfileAction.Request();
            secReq.buyerName = 'Arjun Kumar';
            List<QailloFindBuyerProfileAction.Response> secRes = QailloFindBuyerProfileAction.findBuyerProfile(
                new List<QailloFindBuyerProfileAction.Request>{ secReq }
            );
            System.assertEquals(false, secRes[0].success);
            System.assertEquals(false, secRes[0].buyerFound);
        }
        Test.stopTest();
    }
}
