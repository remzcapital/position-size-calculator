// SPDX-License-Identifier: MIT
// Synthetic terminal for the C++-compatible subset used in the MQL5 script.
// See README for the two preprocessing steps. No platform or network access.
#include <cassert>
#include <cfloat>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <iostream>
#include <string>

using std::string;
enum ENUM_ORDER_TYPE { ORDER_TYPE_BUY, ORDER_TYPE_SELL };
enum Property { SYMBOL_TRADE_TICK_SIZE, SYMBOL_VOLUME_MIN,
                SYMBOL_VOLUME_MAX, SYMBOL_VOLUME_STEP, ACCOUNT_CURRENCY };
const char* _Symbol = "TEST";
double tickSize, minLot, maxLot, lotStep, factor;
bool quotes, specs;
int probes, changeOn;
string printed, alerted;

bool MathIsValidNumber(double x) { return std::isfinite(x); }
double MathAbs(double x) { return std::abs(x); }
double MathRound(double x) { return std::round(x); }
double MathCeil(double x) { return std::ceil(x); }
double MathFloor(double x) { return std::floor(x); }
double NormalizeDouble(double x, int n) {
    double scale = std::pow(10.0, n);
    return std::round(x * scale) / scale;
}
void ResetLastError() {}
int GetLastError() { return 123; }
string AccountInfoString(Property id) {
    assert(id == ACCOUNT_CURRENCY);
    return "EUR";
}
bool SymbolInfoDouble(string symbol, Property id, double& out) {
    assert(symbol == "TEST");
    const double values[] = {tickSize, minLot, maxLot, lotStep};
    out = values[id];
    return specs;
}
bool OrderCalcProfit(ENUM_ORDER_TYPE side, string symbol, double lots,
                     double entry, double stop, double& pnl) {
    assert(symbol == "TEST" && lots >= minLot && lots <= maxLot);
    assert(std::abs(lots / lotStep - std::round(lots / lotStep)) < 1e-7);
    ++probes;
    const double move = side == ORDER_TYPE_BUY ? stop - entry : entry - stop;
    pnl = move * lots * factor * (probes == changeOn ? 2 : 1);
    return quotes;
}
const char* arg(const string& s) { return s.c_str(); }
template<typename T> T arg(T v) { return v; }
template<typename... T> string StringFormat(const char* fmt, T... values) {
    char buf[512];
    std::snprintf(buf, sizeof buf, fmt, arg(values)...);
    return buf;
}
void Print(string msg) { printed = msg; }
void Alert(string msg) { alerted = msg; }

#include "calculator.inc"

void reset() {
    Side = PSC_LONG;
    EntryPrice = 100;
    StopPrice = 98;
    RiskBudget = 105;
    RiskCurrency = "EUR";
    CommissionPerLot = 2;
    tickSize = 0.01;
    minLot = lotStep = 0.1;
    maxLot = 20;
    factor = 10 * 0.9; // 10 USD per price unit per lot, 0.9 EUR per USD
    quotes = specs = true;
    probes = changeOn = 0;
    printed.clear();
    alerted.clear();
}
int cases = 0;
void check(const string& expected) {
    OnStart();
    assert(printed == alerted && !printed.empty());
    if (printed.find(expected) == string::npos) {
        std::cerr << "Expected " << expected << ", got " << printed << '\n';
        std::exit(1);
    }
    ++cases;
    reset();
}

int main() {
    reset();
    check("Long | 5.20000000 lots\nEstimated stop risk 104.00000000 / 105.00000000 EUR"
          "\nIncluded round-trip fee 10.40000000 EUR");
    Side = PSC_SHORT; StopPrice = 102; check("Short | 5.20000000 lots");
    StopPrice = 102; check("below entry");
    Side = PSC_SHORT; check("above entry");
    StopPrice = EntryPrice; check("below entry");
    EntryPrice = 0; check("positive entry");
    StopPrice = 98.005; check("multiples");
    RiskCurrency = ""; check("currency code");
    RiskCurrency = "USD"; check("currency code");
    RiskBudget = 0; check("positive cash");
    RiskBudget = 1.99; check("0 lots.");
    RiskBudget = 2; check("0.10000000 lots");
    RiskBudget = 104.99; lotStep = minLot = 0.25; check("5.00000000 lots");
    maxLot = 0.35; check("0.30000000 lots");
    lotStep = 0; check("specification");
    CommissionPerLot = -1; check("nonnegative");
    CommissionPerLot = 0; check("5.80000000 lots");
    specs = false; check("specification");
    quotes = false; check("OrderCalcProfit failed");
    factor = 0; check("No measurable");
    factor = -1; check("No measurable");
    maxLot = minLot; RiskBudget = 2; changeOn = 2; check("changed above budget");
    std::cout << cases << " synthetic MT5 script checks passed\n";
}
