import { LightningElement, api } from 'lwc';
import getLabResults from '@salesforce/apex/LabResultsRelatedListController.getLabResults';

const DATE_TIME_ATTRIBUTES = { year: 'numeric', month: 'short', day: '2-digit', hour: '2-digit', minute: '2-digit' };

const COLUMNS = [
    {
        label: 'Lab Test Required Name',
        fieldName: 'recordUrl',
        type: 'url',
        typeAttributes: { label: { fieldName: 'name' }, target: '_blank' },
        wrapText: true
    },
    { label: 'Test', fieldName: 'testName', type: 'text', wrapText: true },
    { label: 'Method', fieldName: 'method', type: 'text', wrapText: true },
    { label: 'Status', fieldName: 'status', type: 'text', wrapText: true },
    { label: 'Result Value', fieldName: 'resultValue', type: 'text', wrapText: true },
    { label: 'Flag Result', fieldName: 'flagResult', type: 'text', wrapText: true },
    { label: 'Unit of Measure', fieldName: 'unitOfMeasure', type: 'text', wrapText: true },
    { label: 'Physical Quantity', fieldName: 'physicalQuantity', type: 'text', wrapText: true },
    { label: 'Test Date', fieldName: 'testDate', type: 'date', typeAttributes: DATE_TIME_ATTRIBUTES },
    { label: 'Reported On', fieldName: 'reportedOn', type: 'date', typeAttributes: DATE_TIME_ATTRIBUTES }
];

export default class PHOCSLabResultsRelatedList extends LightningElement {
    @api recordId;

    columns = COLUMNS;
    results = [];
    isLoading = false;
    errorMessage = '';

    get hasRecords() {
        return this.results.length > 0;
    }

    get cardTitle() {
        return this.hasRecords ? `Lab Results (${this.results.length})` : 'Lab Results';
    }

    connectedCallback() {
        this.loadData();
    }

    async loadData() {
        if (!this.recordId) {
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        try {
            const data = await getLabResults({ caseId: this.recordId });

            this.results = (data || []).map((row) => ({
                ...row,
                recordUrl: `/lightning/r/LabTestRequired__c/${row.id}/view`
            }));
        } catch (error) {
            this.results = [];
            this.errorMessage = error?.body?.message || error?.message || 'Unable to load the lab results.';
        } finally {
            this.isLoading = false;
        }
    }
}