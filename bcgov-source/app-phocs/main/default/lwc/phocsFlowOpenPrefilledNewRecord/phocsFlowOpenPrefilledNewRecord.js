import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { encodeDefaultFieldValues } from "lightning/pageReferenceUtils";

export default class PhocsFlowOpenPrefilledNewRecord extends NavigationMixin(
  LightningElement
) {
  @api objectApiName;
  @api recordTypeId;
  @api defaultFieldValues; // JSON: field API name -> value

  errorMessage;
  hasNavigated = false;

  connectedCallback() {
    this.openNewRecordPage();
  }

  openNewRecordPage() {
    if (this.hasNavigated) {
      return;
    }
    this.hasNavigated = true;

    let defaults;
    try {
      defaults = this.parseDefaults();
    } catch (error) {
      this.errorMessage =
        "The default values for the new record could not be read. Please contact your administrator.";
      return;
    }

    const state = { nooverride: "1" };
    if (this.recordTypeId) {
      state.recordTypeId = this.recordTypeId;
    }
    if (Object.keys(defaults).length > 0) {
      state.defaultFieldValues = encodeDefaultFieldValues(defaults);
    }

    // The flow is not finished here: finishing the flow action reopens the New page without its defaults
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: this.objectApiName,
        actionName: "new"
      },
      state
    });
  }

  parseDefaults() {
    if (!this.defaultFieldValues) {
      return {};
    }
    const parsed = JSON.parse(this.defaultFieldValues);
    return Object.keys(parsed).reduce((result, fieldName) => {
      const value = parsed[fieldName];
      if (value !== null && value !== undefined) {
        result[fieldName] = value;
      }
      return result;
    }, {});
  }
}
