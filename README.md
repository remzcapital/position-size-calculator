# Position Size Calculator

**TradingView · Pine Script v6** &nbsp; | &nbsp; **MetaTrader 5 · MQL5** &nbsp; | &nbsp; [MIT](LICENSE)

[Русский](#ru) · [English](#en) · [Тесты / Tests](#tests)

**Константин Ремезов / Konstantin Remezov** · Remz Capital Research  
[trading-signal.pro](https://trading-signal.pro/) · [GitHub](https://github.com/remzcapital) · [Блог / Blog](https://smart-lab.ru/my/KonstantinRemezov/)

<a id="ru"></a>
## Калькулятор размера позиции

Введите цену входа, стоп и сумму, которой готовы рискнуть. Калькулятор покажет объём и оценку убытка при выходе по стопу с учётом комиссии. Он не отправляет заявки, не устанавливает стоп и не запрашивает баланс.

| Платформа | Файл | Результат |
| --- | --- | --- |
| TradingView | [Индикатор Pine v6](PositionSizeCalculator.pine) | Таблица на графике |
| MetaTrader 5 | [Скрипт MQL5](PositionSizeCalculator.mq5) | Окно сообщения и журнал «Эксперты» |

### Параметры

- **Long** требует стоп ниже входа, **Short** выше. Обе цены должны быть положительными и кратными шагу цены.
- **Бюджет риска** задаётся суммой в валюте счёта. Если лимит задан в процентах, сначала переведите его в сумму.
- **Комиссия** за вход и выход вместе указывается на одну единицу объёма в валюте счёта. Например, при 1 EUR за сторону на лот укажите 2 EUR.
- Объём кратен шагу и округляется вниз. Если минимальный допустимый объём превышает бюджет, позиция не рассчитывается. Калькулятор никогда не увеличивает объём до минимума за счёт превышения бюджета.

### TradingView

1. Создайте индикатор в Pine Editor, замените его текст содержимым файла `PositionSizeCalculator.pine`, сохраните и нажмите **Add to chart**.
2. В настройках **Inputs** укажите направление, вход, стоп, код валюты счёта, денежный бюджет и комиссию. Проверьте регистр кода, например `USD`.
3. Укажите шаг и минимум в одной единице объёма. Множитель контракта равен стоимости изменения цены на 1,0 для одной единицы объёма в валюте инструмента. При 0 используется `syminfo.pointvalue`. Для лотов вручную задайте стоимость на лот, если график считает в других единицах.
4. Валюта инструмента берётся из `syminfo.currency`. Если валюты различаются, введите, сколько единиц валюты счёта даёт одна единица валюты инструмента. Без курса расчёт остановится. При совпадении валют курс равен 1. После смены графика перепроверьте все параметры.

### MetaTrader 5

1. Выберите **Файл → Открыть каталог данных**. Скопируйте `PositionSizeCalculator.mq5` в `MQL5/Scripts`. Откройте его в MetaEditor и нажмите **F7**.
2. Обновите список **Навигатор → Скрипты** в терминале и запустите скрипт на графике нужного символа. Укажите направление, цены, бюджет, комиссию на лот и точный код валюты счёта. При несовпадении валют скрипт остановится.
3. Проверьте результат в окне сообщения или на вкладке **Эксперты**. Скрипт выполняется один раз. При изменении условий запустите его заново. Разрешение на автоматическую торговлю не требуется.

Скрипт получает шаг цены, минимум, максимум и шаг лота из спецификации символа. Он ищет наибольший допустимый объём двоичным поиском и повторно проверяет риск через `OrderCalcProfit`. Для пересчёта нужны котировки терминала. Из свойств счёта скрипт читает только код валюты.

### Формула и пример

Для линейного контракта убыток на единицу объёма равен `|вход − стоп| × множитель × курс + комиссия`. Объём равен `floor(бюджет / убыток на единицу / шаг) × шаг`. В MT5 результат по цене оценивает терминал для проверяемого количества лотов.

Возьмём искусственный инструмент в USD с шагом цены 0,01. Вход 100, множитель 10 USD, курс 0,9 EUR за USD, комиссия 2 EUR, минимум и шаг 0,1. При бюджете 105 EUR и стопе 98 для Long или 102 для Short получаем **5,2 единицы**. Риск равен **104 EUR**, включая 10,40 EUR комиссии. Следующий шаг дал бы 106 EUR. При бюджете 1,99 EUR даже минимум потребует 2 EUR.

### Ограничения

Расчёт предполагает выход точно по стопу. Разрывы цены, проскальзывание, спред сверх указанных цен, свопы и нелинейные тарифы могут изменить убыток. Проверки маржи, открытых позиций и суммарного лимита брокера нет. Pine рассчитан на линейные контракты и не проверяет спецификации брокера, код счёта или актуальность курса. Используйте обычный ценовой график. Поддерживаются до 8 знаков дробной части объёма и до 10¹² шагов. На границе шага из-за точности вычислений возможен меньший объём. Это инструмент оценки риска. До использования сверьте параметры с брокером.

<a id="en"></a>
## Position sizing

Enter a planned entry, stop and cash risk budget. The calculator estimates position size and loss at the stop, including commission. Neither version places orders, sets a stop or reads a balance.

### TradingView

1. Create an indicator in Pine Editor. Replace the template with [PositionSizeCalculator.pine](PositionSizeCalculator.pine), save and select **Add to chart**.
2. Under **Inputs**, set direction, entry, stop, account currency, cash budget and the combined entry and exit fee per volume unit in account currency. For **Long**, put the stop below entry. For **Short**, put it above. Both prices must be positive tick multiples.
3. Enter minimum volume and step in the same units. The multiplier is the value in chart currency of a 1.0 price change for one unit of volume. Zero selects `syminfo.pointvalue`. If sizing in lots while the chart uses individual units, enter the multiplier for one lot.
4. Check the chart currency (`syminfo.currency`) and the case-sensitive account currency code. If they differ, enter **account currency per one unit of chart currency**. A missing cross rate blocks the estimate. Matching currencies use 1. Read the table in the top right. Recheck all settings after switching symbols.

### MetaTrader 5

1. Choose **File → Open Data Folder**, copy [PositionSizeCalculator.mq5](PositionSizeCalculator.mq5) to `MQL5/Scripts`, open it in MetaEditor and press **F7**.
2. Refresh **Navigator → Scripts**. Run the script on the symbol's chart and set direction, prices, cash budget, exact account currency code and round-trip commission per lot in that currency. A mismatch stops the calculation.
3. Read the dialog or the **Experts** tab. Run again when conditions change. No automated trading permission is required.

The script uses the symbol's price tick, minimum, maximum and lot step. It searches whole step counts using `OrderCalcProfit`, then checks the chosen volume again. It requires terminal quotes and conversion rates. The only account property explicitly queried is the currency code.

### Calculation and example

For a linear contract, `loss per unit = |entry − stop| × multiplier × FX + fee`. Size is `floor(budget / loss per unit / step) × step`. If the minimum would exceed the budget, no size is suggested. MT5 estimates the price loss for each candidate volume using the terminal.

Use a synthetic USD symbol with a 0.01 tick, entry 100, multiplier 10 USD, 0.9 EUR per USD, 2 EUR round-trip fee, minimum and step 0.1. With a 105 EUR budget, a Long stop at 98 or a Short stop at 102 gives a loss of 20 EUR per unit. **5.2 units** risk **104 EUR**, including 10.40 EUR in fees. The next step would risk 106 EUR. At 1.99 EUR even the minimum costs too much.

### Limitations

This estimate assumes an exit at the stated stop. Gaps, slippage, additional spread, financing and nonlinear fees can change realized losses. Margin, open exposure and aggregate broker limits are outside the calculation. Pine assumes a linear contract, uses manual broker settings and cannot verify account currency or rate freshness. Use a standard price chart. Volume precision is limited to 8 decimals and the range to 10¹² steps. Floating-point boundaries may reduce size by a step. Verify the contract and fees with your broker.

<a id="tests"></a>
## Тесты / Tests

Запускайте команды в корне проекта в оболочке POSIX. Все цены, курсы и спецификации синтетические.  
Run from the project root in a POSIX shell. All prices, exchange rates and contract specifications are synthetic.

**Pine** · Node.js 22+ · [test_pine.mjs](test_pine.mjs)

```sh
npm install --no-save --ignore-scripts --no-package-lock pinets@0.13.1
node --test test_pine.mjs
```

19 проверок читают таблицу самого индикатора в PineTS. Это сторонняя среда. Компиляцию в TradingView нужно проверять отдельно.  
19 tests read the actual indicator table in PineTS. This third-party runtime does not verify compilation in TradingView.

**MT5** · C++17 · [test_mt5.cpp](test_mt5.cpp)

```sh
tmp=$(mktemp -d)
sed '/^#property/d; s/^input //' PositionSizeCalculator.mq5 > "$tmp/calculator.inc"
c++ -std=c++17 -I"$tmp" test_mt5.cpp -o "$tmp/test_mt5"
"$tmp/test_mt5"
```

22 проверки вызывают `OnStart` с имитацией функций терминала. Для C++ удаляются только директивы свойств и ключевое слово `input`. Отдельно проверяйте работу с котировками в демотерминале.  
22 checks call `OnStart` with simulated terminal functions. Only property directives and the `input` keyword are removed for C++. Verify live quote handling separately in a demo terminal.

[TradingView symbol data](https://www.tradingview.com/pine-script-docs/concepts/chart-information/) · [MQL5 OrderCalcProfit](https://www.mql5.com/en/docs/trading/ordercalcprofit) · [MQL5 symbol properties](https://www.mql5.com/en/docs/constants/environment_state/marketinfoconstants) · [Citation](CITATION.cff)
