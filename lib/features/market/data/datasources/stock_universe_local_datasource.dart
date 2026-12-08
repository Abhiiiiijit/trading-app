import '../models/stock_model.dart';

/// The fixed set of 10 stocks and their starting (previous close) prices.
final class StockUniverseLocalDataSource {
  const StockUniverseLocalDataSource();

  static const List<StockModel> _stocks = [
    StockModel(
      symbol: 'RELIANCE',
      name: 'Reliance Industries',
      previousClosePaise: 294535,
    ),
    StockModel(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      previousClosePaise: 381205,
    ),
    StockModel(symbol: 'INFY', name: 'Infosys', previousClosePaise: 153270),
    StockModel(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank',
      previousClosePaise: 164210,
    ),
    StockModel(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank',
      previousClosePaise: 124890,
    ),
    StockModel(
      symbol: 'SBIN',
      name: 'State Bank of India',
      previousClosePaise: 81245,
    ),
    StockModel(symbol: 'ITC', name: 'ITC', previousClosePaise: 43285),
    StockModel(
      symbol: 'LT',
      name: 'Larsen & Toubro',
      previousClosePaise: 356120,
    ),
    StockModel(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel',
      previousClosePaise: 158760,
    ),
    StockModel(
      symbol: 'AXISBANK',
      name: 'Axis Bank',
      previousClosePaise: 116355,
    ),
  ];

  List<StockModel> stocks() => _stocks;
}
