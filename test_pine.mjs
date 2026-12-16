// SPDX-License-Identifier: MIT
// Run with Node.js and pinets@0.13.1. No market data or external services.
import { strict as assert } from "node:assert";
import { readFileSync } from "node:fs";
import test from "node:test";
import { Indicator, PineTS } from "pinets";

const code = readFileSync(new URL("./PositionSizeCalculator.pine", import.meta.url), "utf8");
const candles = [0, 1, 2].map(n => ({
  openTime: 1704067200000 + n * 60000,
  closeTime: 1704067259999 + n * 60000,
  open: 100, high: 101, low: 99, close: 100, volume: 1000
}));

const cash = "Cash risk in account currency";
const fee = "Round-trip fee per unit";
const fx = "Account currency per 1 chart currency";
const contract = "Contract multiplier (0 = chart)";
const step = "Volume step";
const min = "Minimum volume";
const ccy = "Account currency";

async function panel(changes = {}, spec = {}) {
  const source = {
    getMarketData: async () => candles,
    getSymbolInfo: async () => ({
      ticker: "TEST", tickerid: "TEST", currency: "USD", mintick: 0.01,
      pointvalue: 1, timezone: "UTC", pricescale: 100, minmove: 1, ...spec
    })
  };
  const indicator = new Indicator(code);
  Object.assign(indicator.inputs, {
    Direction: "Long", Entry: 100, Stop: 98, [ccy]: "EUR", [cash]: 105,
    [fee]: 2, [fx]: 0.9, [contract]: 10, [step]: 0.1, [min]: 0.1, ...changes
  });
  const result = await new PineTS(source, "TEST", "1", candles.length).run(indicator);
  const rows = result.plots.__tables__.data[0].value[0].cells;
  return rows.map(row => row[1].text);
}

for (const [label, inputs, spec, quantity, risk, fees] of [
  ["long, convert USD to EUR before adding fees", {}, {}, 5.2, 104, 10.4],
  ["short, same stop distance", {Direction: "Short", Stop: 102}, {}, 5.2, 104, 10.4],
  ["same currency ignores FX", {[ccy]: "USD", [fx]: 9, [cash]: 100}, {}, 4.5, 99, 9],
  ["chart multiplier, zero fee", {[contract]: 0, [fee]: 0}, {pointvalue: 10}, 5.8, 104.4, 0],
  ["quarter steps", {[step]: 0.25, [min]: 0.25, [cash]: 104.99}, {}, 5, 100, 10],
  ["exact minimum", {[cash]: 2}, {}, 0.1, 2, 0.2],
  ["fractional prices", {Entry: 100.25, Stop: 99.75, [step]: 1, [min]: 1}, {}, 16, 104, 32]
]) {
  test(label, async () => {
    const rows = await panel(inputs, spec);
    assert.equal(rows[0], "Estimate");
    assert.deepEqual(rows.slice(6).map(Number), [quantity, risk, fees]);
    assert.ok(Number(rows[7]) <= (inputs[cash] ?? 105));
  });
}

for (const [label, inputs, spec, error] of [
  ["missing chart currency", {}, {currency: ""}, /Chart currency/],
  ["missing risk currency", {[ccy]: ""}, {}, /account currency/],
  ["missing exchange rate", {[fx]: 0}, {}, /EUR per USD/],
  ["missing multiplier", {[contract]: 0}, {pointvalue: 0}, /multiplier/],
  ["missing budget", {[cash]: 0}, {}, /budget/],
  ["missing price", {Entry: 0}, {}, /positive entry/],
  ["flat stop", {Stop: 100}, {}, /Long stop/],
  ["wrong long", {Stop: 102}, {}, /Long stop/],
  ["wrong short", {Direction: "Short"}, {}, /Short stop/],
  ["off tick", {Stop: 98.005}, {}, /tick increments/],
  ["below minimum", {[cash]: 1.99}, {}, /Below minimum/],
  ["minimum above rounded volume", {[min]: 5.25}, {}, /Below minimum/]
]) {
  test(label, async () => {
    const rows = await panel(inputs, spec);
    assert.match(rows[0], error);
    assert.deepEqual(rows.slice(6), ["-", "-", "-"]);
  });
}
