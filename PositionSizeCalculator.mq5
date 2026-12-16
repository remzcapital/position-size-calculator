// SPDX-License-Identifier: MIT
// PositionSizeCalculator.mq5 | Konstantin Remezov, Remz Capital Research
#property copyright "Konstantin Remezov, Remz Capital Research"
#property link "https://trading-signal.pro/"
#property version "1.00"
#property description "Estimate lots at a stop. Calculation only."
#property script_show_inputs

enum RiskSide
  {
   PSC_LONG,  // Long
   PSC_SHORT  // Short
  };

input RiskSide Side = PSC_LONG;
input double EntryPrice = 0.0;
input double StopPrice = 0.0;
input double RiskBudget = 0.0;       // Cash risk budget
input string RiskCurrency = "";      // Exact account currency code
input double CommissionPerLot = 0.0; // Round trip per lot in risk currency

bool Positive(const double x)
  {
   return MathIsValidNumber(x) && x > 0.0 && x < DBL_MAX;
  }

bool IsTickAligned(const double price, const double tick)
  {
   const double ticks = price / tick;
   return Positive(ticks) && MathRound(ticks) >= 1.0 &&
          MathAbs(ticks - MathRound(ticks)) <= 1e-7;
  }

// A zero or positive P/L is not a measurable loss.
string Estimate(const double lots, double &risk)
  {
   const ENUM_ORDER_TYPE action = Side == PSC_LONG ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double pnl = 0.0;
   ResetLastError();
   if(!OrderCalcProfit(action, _Symbol, lots, EntryPrice, StopPrice, pnl))
      return StringFormat("OrderCalcProfit failed (%d). Check quotes and conversion rates.",
                          GetLastError());
   if(!Positive(-pnl))
      return "No measurable stop loss. Check the symbol, prices and quotes.";
   risk = -pnl + lots * CommissionPerLot;
   if(!Positive(risk))
      return "Invalid estimated risk.";
   return "";
  }

string Calculate()
  {
   if(RiskCurrency == "" || RiskCurrency != AccountInfoString(ACCOUNT_CURRENCY))
      return "Enter the exact account currency code for the budget and fees.";
   if(!Positive(RiskBudget) || !MathIsValidNumber(CommissionPerLot) ||
      CommissionPerLot < 0.0 || CommissionPerLot == DBL_MAX)
      return "Use a positive cash budget and a nonnegative round-trip fee.";
   if(!Positive(EntryPrice) || !Positive(StopPrice))
      return "Enter positive entry and stop prices.";
   if((Side == PSC_LONG && StopPrice >= EntryPrice) ||
      (Side == PSC_SHORT && StopPrice <= EntryPrice))
      return "Stop must be below entry for Long and above entry for Short.";

   double tick, minimum, maximum, step;
   if(!SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE, tick) ||
      !SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN, minimum) ||
      !SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX, maximum) ||
      !SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP, step) ||
      !Positive(tick) || !Positive(minimum) || !Positive(maximum) ||
      !Positive(step) || maximum < minimum)
      return "Missing or invalid tick size or volume specification.";
   if(!IsTickAligned(EntryPrice, tick) || !IsTickAligned(StopPrice, tick))
      return "Entry and stop must be multiples of the symbol tick size.";
   if(MathAbs(NormalizeDouble(step, 8) - step) > step * 1e-12 ||
      maximum / step > 1e12)
      return "Unsupported volume precision or range.";

   // Only consider whole step counts within the broker's limits.
   long low = (long)MathCeil(minimum / step - 1e-7);
   long high = (long)MathFloor(maximum / step + 1e-7);
   if(NormalizeDouble(low * step, 8) < minimum)
      low++;
   if(NormalizeDouble(high * step, 8) > maximum)
      high--;
   if(low < 1 || low > high)
      return "No valid volume in the symbol's lot range.";

   // At fixed prices and rates, estimated loss increases with volume.
   // Every probe uses an allowed lot size, even if a full lot is unavailable.
   long best = 0;
   double risk = 0.0;
   while(low <= high)
     {
      const long mid = low + (high - low) / 2;
      const double probe = NormalizeDouble(mid * step, 8);
      const string failure = Estimate(probe, risk);
      if(failure != "")
         return failure;
      if(risk <= RiskBudget)
        {
         best = mid;
         low = mid + 1;
        }
      else
         high = mid - 1;
     }
   if(best == 0)
      return "0 lots. The smallest valid volume exceeds the risk budget.";

   const double lots = NormalizeDouble(best * step, 8);
   const string error = Estimate(lots, risk);
   if(error != "")
      return error;
   if(risk > RiskBudget)
      return "Estimated risk changed above budget. Recalculate with fresh quotes.";

   return StringFormat("%s %s | %.8f lots\nEstimated stop risk %.8f / %.8f %s"
                       "\nIncluded round-trip fee %.8f %s",
                       _Symbol, Side == PSC_LONG ? "Long" : "Short", lots,
                       risk, RiskBudget, RiskCurrency, lots * CommissionPerLot, RiskCurrency);
  }

void OnStart()
  {
   const string result = Calculate();
   Print(result);
   Alert(result);
  }
