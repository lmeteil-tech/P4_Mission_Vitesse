import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord,deleteRecord } from 'lightning/uiRecordApi';
import AMOUNT_FIELD from '@salesforce/schema/Opportunity.Amount';
import getOpportunityProducts from '@salesforce/apex/OpportunityProductController.getOpportunityProducts';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from 'lightning/refresh';
import LightningConfirm from 'lightning/confirm';

import TABLE_NAME from '@salesforce/label/c.LWC_OppProducts_Table_Name';
import COL_PRODUCT_NAME from '@salesforce/label/c.OppProducts_Col_ProductName';
import COL_QUANTITY from '@salesforce/label/c.OppProducts_Col_ProductQuantity';
import COL_QUANTITY_STOCK from '@salesforce/label/c.OppProducts_Col_QuantityStock';
import COL_UNIT_PRICE from '@salesforce/label/c.OppProducts_Col_UnitPrice';
import COL_TOTAL_PRICE from '@salesforce/label/c.OppProducts_Col_TotalPrice';
import BTN_SEE_PRODUCT from '@salesforce/label/c.OppProducts_Bouton_See_Product';
import BTN_REFRESH from '@salesforce/label/c.OppProducts_bouton_Refresh';
import BTN_DELETE from '@salesforce/label/c.OppProducts_bouton_Delete';
import MSG_STOCK_ERROR from '@salesforce/label/c.OppProducts_Message_stock_error';
import MSG_ZERO_LINE from '@salesforce/label/c.OppProducts_Message_zero_line';
import TOAST_DELETE_SUCCESS from '@salesforce/label/c.OppProducts_Toast_Delete_Success';
import TOAST_DELETE_ERROR from '@salesforce/label/c.OppProducts_Toast_Delete_Error';
import MSG_CONFIRM_DELETE from '@salesforce/label/c.OppProducts_Message_Confirm_Delete';
import TITLE_CONFIRM_DELETE from '@salesforce/label/c.OppProducts_Ent_te_message_confirmation_delete';
import HAS_SEE_PRODUCT from '@salesforce/customPermission/See_Product_From_Opportunity';

const STOCK_ERROR_CLASS = 'slds-text-color_error slds-text-title_bold';

const COLUMNS = [
    { label: COL_PRODUCT_NAME, fieldName: 'productName' },
    {
        label: COL_QUANTITY,
        fieldName: 'quantity',
        type: 'number',
        cellAttributes: { class: { fieldName: 'stockClass' } }
    },
    { label: COL_UNIT_PRICE, fieldName: 'unitPrice', type: 'currency' },
    { label: COL_TOTAL_PRICE, fieldName: 'totalPrice', type: 'currency' },
    {
        label: COL_QUANTITY_STOCK,
        fieldName: 'quantityInStock',
        type: 'number',
        cellAttributes: { class: { fieldName: 'stockClass' } }
    },
    {
        label: BTN_DELETE,
        type: 'button-icon',
        typeAttributes: {
            iconName: 'utility:delete',
            alternativeText: BTN_DELETE,
            name: 'deleteLine',
        }
        
    },
    {
        label: BTN_SEE_PRODUCT,
        type: 'button',
        typeAttributes: {
            iconName: 'utility:preview',
            label: BTN_SEE_PRODUCT,
            name: 'seeProduct',
            variant: 'brand'
        }
    }
];

export default class OpportunityProductTable extends NavigationMixin(LightningElement) {
    @api recordId;

    rows = [];
    errorMessage;

    labels = {
        tableName: TABLE_NAME,
        stockError: MSG_STOCK_ERROR,
        zeroLine: MSG_ZERO_LINE,
        refresh:BTN_REFRESH
    };

    // Le champ Amount est recalculé quand une ligne de produit change :
    // chaque émission du wire déclenche un rechargement des lignes.
    @wire(getRecord, { recordId: '$recordId', fields: [AMOUNT_FIELD] })
    wiredOpportunity({ data, error }) {
        if (data) {
            this.loadProducts();
        } else if (error) {
            this.handleError(error);
        }
    }

    async loadProducts() {
        try {
            const lines = await getOpportunityProducts({ opportunityId: this.recordId });
            this.rows = lines.map((line) => {
                const quantityInStock = line.Product2?.QuantityInStock__c ?? 0;
                const hasStockIssue = line.Quantity > quantityInStock;
                return {
                    id: line.Id,
                    productId: line.Product2Id,
                    productName: line.Product2?.Name,
                    quantity: line.Quantity,
                    quantityInStock,
                    unitPrice: line.UnitPrice,
                    totalPrice: line.TotalPrice,
                    hasStockIssue,
                    stockClass: hasStockIssue ? STOCK_ERROR_CLASS : ''
                };
            });
            this.errorMessage = undefined;
        } catch (error) {
            this.handleError(error);
        }
    }

    async deleteRow(lineId) {
        const confirmed = await LightningConfirm.open({
            message: MSG_CONFIRM_DELETE,
            label: TITLE_CONFIRM_DELETE,
            theme: 'warning'
        });
        if (!confirmed) {
            return;
        }
    try {
        await deleteRecord(lineId);
        this.dispatchEvent(
            new ShowToastEvent({
                title: TOAST_DELETE_SUCCESS,
                variant: 'success'
            })  
        );
        this.dispatchEvent(new RefreshEvent());
        await this.loadProducts();
    } catch (error) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: TOAST_DELETE_ERROR,
                message: error?.body?.message || error?.message || '',
                variant: 'error'
            })
        );
    }
}
    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;   
        switch(actionName) {
            case 'deleteLine':
                this.deleteRow(row.id);
                break;
            case 'seeProduct':
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                    recordId: row.productId,
                    objectApiName: 'Product2',
                    actionName: 'view'}
                });
            break;
        }
    }

    handleRefresh(){
        this.loadProducts();
    }

    handleError(error) {
        this.rows = [];
        this.errorMessage = error?.body?.message || error?.message || 'Unknown error';
    }

    get columns() {
    if (HAS_SEE_PRODUCT) {
        return COLUMNS;
    }
    return COLUMNS.filter((column) => column.typeAttributes?.name !== 'seeProduct');
    }
    
    get hasRows() {
        return this.rows.length > 0;
    }

    get isEmpty() {
        return this.rows.length === 0 && !this.errorMessage;
    }

    get hasStockError() {
        return this.rows.some((row) => row.hasStockIssue);
    }
}
