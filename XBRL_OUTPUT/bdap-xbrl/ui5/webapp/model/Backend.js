sap.ui.define([
  "sap/ui/base/Object"
], function (BaseObject) {
  "use strict";

  /**
   * Adapter verso OData ZBDAP_XBRL_SRV.
   * Offline: usa expected Laimburg se il servizio non è raggiungibile.
   * Nessuna logica contabile: delega al backend ABAP / mock dati attesi.
   */
  return BaseObject.extend("bdap.xbrl.wizard.model.Backend", {

    createRun: function (oSelection) {
      return Promise.resolve({
        runId: "OFFLINE-" + oSelection.bukrs + "-" + oSelection.gjahr + "-" + Date.now(),
        message: "Run creato (offline / OData non collegato)"
      });
    },

    extract: function (sRunId, oSelection) {
      // Mock allineato ai totali Laimburg attesi – sostituito da OData on-system
      var y = Number(oSelection.gjahr);
      var lines;
      if (y === 2026) {
        lines = [
          { voce: "A1", amountSap: 1784150.00, amountAdj: 0, amountFinal: 1784150.00 },
          { voce: "A5", amountSap: 14110494.97, amountAdj: 0, amountFinal: 14110494.97 },
          { voce: "A_TOT", amountSap: 15894644.97, amountAdj: 0, amountFinal: 15894644.97 },
          { voce: "B6", amountSap: 1854987.00, amountAdj: 0, amountFinal: 1854987.00 },
          { voce: "B7", amountSap: 4243587.00, amountAdj: 0, amountFinal: 4243587.00 },
          { voce: "B8", amountSap: 336953.00, amountAdj: 0, amountFinal: 336953.00 },
          { voce: "B9e", amountSap: 9003730.47, amountAdj: 0, amountFinal: 9003730.47 },
          { voce: "B13", amountSap: 357387.50, amountAdj: 0, amountFinal: 357387.50 },
          { voce: "B14", amountSap: 98000.00, amountAdj: 0, amountFinal: 98000.00 },
          { voce: "B_TOT", amountSap: 15894644.97, amountAdj: 0, amountFinal: 15894644.97 },
          { voce: "DIFF", amountSap: 0, amountAdj: 0, amountFinal: 0 }
        ];
      } else {
        lines = [
          { voce: "A1", amountSap: 2096716.25, amountAdj: 0, amountFinal: 2096716.25 },
          { voce: "A5", amountSap: 11274681.03, amountAdj: 0, amountFinal: 11274681.03 },
          { voce: "A_TOT", amountSap: 13371397.28, amountAdj: 0, amountFinal: 13371397.28 },
          { voce: "B6", amountSap: 1902859.61, amountAdj: 0, amountFinal: 1902859.61 },
          { voce: "B7", amountSap: 3910575.62, amountAdj: 0, amountFinal: 3910575.62 },
          { voce: "B8", amountSap: 142379.00, amountAdj: 0, amountFinal: 142379.00 },
          { voce: "B9e", amountSap: 6998852.39, amountAdj: 0, amountFinal: 6998852.39 },
          { voce: "B13", amountSap: 318730.66, amountAdj: 0, amountFinal: 318730.66 },
          { voce: "B14", amountSap: 98000.00, amountAdj: 0, amountFinal: 98000.00 },
          { voce: "B_TOT", amountSap: 13371397.28, amountAdj: 0, amountFinal: 13371397.28 },
          { voce: "DIFF", amountSap: 0, amountAdj: 0, amountFinal: 0 }
        ];
      }
      return Promise.resolve(lines);
    },

    addAdjustment: function (sRunId, oAdj) {
      return Promise.reject(new Error("Rettifiche richiedono OData on-system (motivazione già validata in UI)"));
    },

    runChecks: function (sRunId, aLines) {
      var oTot = aLines.find(function (l) { return l.voce === "DIFF"; });
      var ok = oTot && Math.abs(Number(oTot.amountFinal)) < 0.01;
      return Promise.resolve([{
        code: "PREVBUD_BALANCE",
        message: ok ? "Pareggio CE OK" : "Differenza A-B diversa da zero",
        severity: ok ? "Success" : "Error",
        blocking: !ok
      }]);
    },

    finalize: function (sRunId, oSelection) {
      var sFile = oSelection.gjahr + "227543112942993401" + oSelection.docType + ".xbrl";
      return Promise.resolve({ fileName: sFile });
    },

    download: function (sFileName) {
      // On-system: media OData. Offline: solo toast nome file.
      sap.m.MessageToast.show(sFileName);
    }
  });
});
