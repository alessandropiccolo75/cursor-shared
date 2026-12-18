sap.ui.define([
  "sap/ui/core/UIComponent",
  "sap/ui/model/json/JSONModel",
  "sap/ui/model/resource/ResourceModel"
], function (UIComponent, JSONModel, ResourceModel) {
  "use strict";

  return UIComponent.extend("bdap.xbrl.wizard.Component", {
    metadata: {
      manifest: "json"
    },

    init: function () {
      UIComponent.prototype.init.apply(this, arguments);

      var oAppModel = new JSONModel({
        busy: false,
        runId: "",
        selection: {
          bukrs: "LAIM",
          gjahr: new Date().getFullYear(),
          docType: "PREVBUD",
          categories: "10",
          wbs: "LAIBD990001",
          rfMethod: "A",
          resumeRunId: ""
        },
        lines: [],
        checks: [],
        adjustments: [],
        lastFileName: ""
      });
      this.setModel(oAppModel, "app");

      var i18n = new ResourceModel({ bundleName: "bdap.xbrl.wizard.i18n.i18n" });
      this.setModel(i18n, "i18n");

      this.getRouter().initialize();
    }
  });
});
