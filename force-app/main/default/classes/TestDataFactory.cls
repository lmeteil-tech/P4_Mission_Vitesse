/**
 * Centralise la création des jeux de données utilisés par les classes de test.
 * Chaque méthode retourne les enregistrements créés ; doInsert permet de les modifier avant insertion.
 */
@IsTest
public class TestDataFactory {

    public static Account createAccount(String name, Boolean doInsert) {
        Account acc = new Account(Name = name);
        if (doInsert) {
            insert acc;
        }
        return acc;
    }

    /** Crée deux produits actifs : Banana (stock 10) et Apple (stock 5). */
    public static List<Product2> createProducts(Boolean doInsert) {
        List<Product2> products = new List<Product2>{
            new Product2(Name = 'Banana', IsActive = true, QuantityInStock__c = 10),
            new Product2(Name = 'Apple', IsActive = true, QuantityInStock__c = 5)
        };
        if (doInsert) {
            insert products;
        }
        return products;
    }

    /** Une entrée de Pricebook standard par produit ; unitPrices est parallèle à products. */
    public static List<PricebookEntry> createStandardPricebookEntries(
        List<Product2> products, List<Decimal> unitPrices, Boolean doInsert
    ) {
        Assert.areEqual(products.size(), unitPrices.size(), 'products and unitPrices must have the same size.');
        Id standardPricebookId = Test.getStandardPricebookId();
        List<PricebookEntry> entries = new List<PricebookEntry>();
        for (Integer i = 0; i < products.size(); i++) {
            entries.add(new PricebookEntry(
                Pricebook2Id = standardPricebookId, Product2Id = products[i].Id,
                UnitPrice = unitPrices[i], IsActive = true
            ));
        }
        if (doInsert) {
            insert entries;
        }
        return entries;
    }

    public static Opportunity createOpportunity(String name, Id accountId, Boolean doInsert) {
        Opportunity opp = new Opportunity(
            Name = name, AccountId = accountId, StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30), Pricebook2Id = Test.getStandardPricebookId()
        );
        if (doInsert) {
            insert opp;
        }
        return opp;
    }

    /** Une ligne par entrée ; quantities est parallèle à entries, UnitPrice repris de l'entrée. */
    public static List<OpportunityLineItem> createLineItems(
        Id opportunityId, List<PricebookEntry> entries, List<Integer> quantities, Boolean doInsert
    ) {
        Assert.areEqual(entries.size(), quantities.size(), 'entries and quantities must have the same size.');
        List<OpportunityLineItem> lines = new List<OpportunityLineItem>();
        for (Integer i = 0; i < entries.size(); i++) {
            lines.add(new OpportunityLineItem(
                OpportunityId = opportunityId, PricebookEntryId = entries[i].Id,
                Quantity = quantities[i], UnitPrice = entries[i].UnitPrice
            ));
        }
        if (doInsert) {
            insert lines;
        }
        return lines;
    }

    /**
     * Jeu complet pour les @TestSetup : 1 Account, Banana (2 €) et Apple (3 €),
     * 'Opp With Lines' (4 Banana, 2 Apple) et 'Opp Without Lines'.
     */
    public static void createOpportunityProductDataset() {
        Account acc = createAccount('Test Account', true);
        List<Product2> products = createProducts(true);
        List<PricebookEntry> entries = createStandardPricebookEntries(
            products, new List<Decimal>{ 2, 3 }, true
        );

        Opportunity oppWithLines = createOpportunity('Opp With Lines', acc.Id, false);
        Opportunity oppWithoutLines = createOpportunity('Opp Without Lines', acc.Id, false);
        insert new List<Opportunity>{ oppWithLines, oppWithoutLines };

        createLineItems(oppWithLines.Id, entries, new List<Integer>{ 4, 2 }, true);
    }

    /** Utilisateur du profil Minimum Access ; le test échoue explicitement si le profil est absent. */
    public static User createRestrictedUser(Boolean doInsert) {
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        Assert.isFalse(profiles.isEmpty(), 'Profile "Minimum Access - Salesforce" not found in this org.');

        User restrictedUser = new User(
            Alias = 'restr', Email = 'restricted.user@example.com', EmailEncodingKey = 'UTF-8',
            LastName = 'Restricted', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = profiles[0].Id, TimeZoneSidKey = 'Europe/Paris',
            UserName = 'restricted.user' + System.currentTimeMillis() + '@example.com'
        );
        if (doInsert) {
            insert restrictedUser;
        }
        return restrictedUser;
    }
}
