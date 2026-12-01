@IsTest
private class OpportunityProductControllerTest {

    @TestSetup
    static void setup() {
        Id standardPricebookId = Test.getStandardPricebookId();

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Product2 productBanana = new Product2(Name = 'Banana', IsActive = true, QuantityInStock__c = 10);
        Product2 productApple = new Product2(Name = 'Apple', IsActive = true, QuantityInStock__c = 5);
        insert new List<Product2>{ productBanana, productApple };

        PricebookEntry entryBanana = new PricebookEntry(
            Pricebook2Id = standardPricebookId, Product2Id = productBanana.Id, UnitPrice = 2, IsActive = true
        );
        PricebookEntry entryApple = new PricebookEntry(
            Pricebook2Id = standardPricebookId, Product2Id = productApple.Id, UnitPrice = 3, IsActive = true
        );
        insert new List<PricebookEntry>{ entryBanana, entryApple };

        Opportunity oppWithLines = new Opportunity(
            Name = 'Opp With Lines', AccountId = acc.Id, StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30), Pricebook2Id = standardPricebookId
        );
        Opportunity oppWithoutLines = new Opportunity(
            Name = 'Opp Without Lines', AccountId = acc.Id, StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30), Pricebook2Id = standardPricebookId
        );
        insert new List<Opportunity>{ oppWithLines, oppWithoutLines };

        insert new List<OpportunityLineItem>{
            new OpportunityLineItem(
                OpportunityId = oppWithLines.Id, PricebookEntryId = entryBanana.Id, Quantity = 4, UnitPrice = 2
            ),
            new OpportunityLineItem(
                OpportunityId = oppWithLines.Id, PricebookEntryId = entryApple.Id, Quantity = 2, UnitPrice = 3
            )
        };
    }

    @IsTest
    static void shouldReturnOpportunityProducts() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductController.getOpportunityProducts(opp.Id);
        Test.stopTest();

        Assert.areEqual(2, lines.size(), 'Both lines of the opportunity should be returned.');
        Assert.areEqual('Apple', lines[0].Product2.Name, 'Lines should be sorted by product name.');
        Assert.areEqual('Banana', lines[1].Product2.Name, 'Lines should be sorted by product name.');
    }

    @IsTest
    static void shouldReturnEmptyListWhenOpportunityHasNoLine() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp Without Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductController.getOpportunityProducts(opp.Id);
        Test.stopTest();

        Assert.isTrue(lines.isEmpty(), 'No line should be returned for an opportunity without product.');
    }

    @IsTest
    static void shouldThrowAuraHandledExceptionWhenUserHasNoAccess() {
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        if (profiles.isEmpty()) {
            return; // Profile not available in this org: test skipped.
        }
        User restrictedUser = new User(
            Alias = 'restr', Email = 'restricted.user@example.com', EmailEncodingKey = 'UTF-8',
            LastName = 'Restricted', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = profiles[0].Id, TimeZoneSidKey = 'Europe/Paris',
            UserName = 'restricted.user' + System.currentTimeMillis() + '@example.com'
        );
        insert restrictedUser;
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Boolean exceptionThrown = false;
        System.runAs(restrictedUser) {
            try {
                OpportunityProductController.getOpportunityProducts(opp.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
        }

        Assert.isTrue(exceptionThrown, 'The query error should be converted into an AuraHandledException.');
    }
}
