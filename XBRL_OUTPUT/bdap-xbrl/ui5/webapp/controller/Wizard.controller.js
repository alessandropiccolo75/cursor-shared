sap.ui.define([
  "sap/ui/core/mvc/Controller",
  "sap/m/MessageBox",
  "sap/m/MessageToast",
  "bdap/xbrl/wizard/model/Backend"
], function (Controller, MessageBox, MessageToast, Backend) {
  "use strict";

  return Controller.extend("bdap.xbrl.wizard.controller.Wizard", {

    onInit: function () {
      this._backend = new Backend();
    },

    _app: function () {
      return this.getOwnerComponent().getModel("app");
    },

    onCreateRun: function () {
      var oApp = this._app();
      var oSel = oApp.getProperty("/selection");
      oApp.setProperty("/busy", true);
      this._backend.createRun(oSel).then(function (oRun) {
        oApp.setProperty("/runId", oRun.runId);
        MessageToast.show(oRun.message);
      }).catch(function (e) {
        MessageBox.error(e.message || String(e));
      }).finally(function () {
        oApp.setProperty("/busy", false);
      });
    },

    onExtract: function () {
      var oApp = this._app();
      var sRunId = oApp.getProperty("/runId");
      if (!sRunId) {
        MessageBox.error(this.getView().getModel("i18n").getResourceBundle().getText("errNoRun"));
        return;
      }
      oApp.setProperty("/busy", true);
      this._backend.extract(sRunId, oApp.getProperty("/selection")).then(function (aLines) {
        oApp.setProperty("/lines", aLines);
        MessageToast.show("OK");
      }).catch(function (e) {
        MessageBox.error(e.message || String(e));
      }).finally(function () {
        oApp.setProperty("/busy", false);
      });
    },

    onAddAdjust: function () {
      var oApp = this._app();
      var sVoce = this.byId("adjVoce").getValue();
      var sAmount = this.byId("adjAmount").getValue();
      var sMot = this.byId("adjMotivation").getValue();
      if (!sMot) {
        MessageBox.error(this.getView().getModel("i18n").getResourceBundle().getText("errMotivation"));
        return;
      }
      this._backend.addAdjustment(oApp.getProperty("/runId"), {
        voce: sVoce,
        amount: Number(sAmount),
        motivation: sMot
      }).then(function (aLines) {
        oApp.setProperty("/lines", aLines);
        MessageToast.show("OK");
      }).catch(function (e) {
        MessageBox.error(e.message || String(e));
      });
    },

    onRunChecks: function () {
      var oApp = this._app();
      this._backend.runChecks(oApp.getProperty("/runId"), oApp.getProperty("/lines")).then(function (aChecks) {
        oApp.setProperty("/checks", aChecks);
      });
    },

    onFinalize: function () {
      var oApp = this._app();
      var that = this;
      MessageBox.confirm(this.getView().getModel("i18n").getResourceBundle().getText("confirmFinalize"), {
        onClose: function (sAction) {
          if (sAction !== MessageBox.Action.OK) {
            return;
          }
          that._backend.finalize(oApp.getProperty("/runId"), oApp.getProperty("/selection"), oApp.getProperty("/lines"))
            .then(function (oDoc) {
              oApp.setProperty("/lastFileName", oDoc.fileName);
              MessageToast.show(oDoc.fileName);
            })
            .catch(function (e) {
              MessageBox.error(e.message || String(e));
            });
        }
      });
    },

    onDownload: function () {
      var sName = this._app().getProperty("/lastFileName");
      this._backend.download(sName);
    },

    onNavigationChange: function () {
      // no accounting logic in controller
    }
  });
});
