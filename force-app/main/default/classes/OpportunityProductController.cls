public with sharing class OpportunityProductController {

    /**
     * Retourne les lignes de produits d'une opportunité (tableau LWC opportunityProductTable).
     */
    @AuraEnabled
    public static List<OpportunityLineItem> getOpportunityProducts(Id opportunityId) {
        try {
            return OpportunityProductSelector.getOpportunityProductByOpportunityId(opportunityId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
