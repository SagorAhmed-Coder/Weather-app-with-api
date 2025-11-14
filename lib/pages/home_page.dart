
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  final TextEditingController searchCtrl = TextEditingController();
  bool isLoading = false;
  String? error;
  String? resolvedCity;

  double? hi,lo;


  //currcet data variable
  double? _cTemp;
  double? _cWindKph;
  int? _wCode;
  String? _wText;

  //2 list for hourly and daily
  List<_Hourly> hourlies =[];
  List<_Daily> dailies =[];

  //latitute and lonlitude
  Future<({String city, num lat, num lon})> geoLocation(String city) async {
    Uri uri = Uri.parse("https://geocoding-api.open-meteo.com/v1/search?name=$city&count=1&format=json");
    final response =await http.get(uri);
    if(response.statusCode != 200) throw Exception('Geocoding is failed${response.statusCode}');
    final decodedData = jsonDecode(response.body) as Map<String,dynamic>;

    final result = (decodedData['results'] as List?) ??[];
    if(result.isEmpty) throw Exception("City not found");

    final allData = result.first as Map<String,dynamic>;

    final lat =allData['latitude'] as num;
    final lon =allData['longitude'] as num;

    final name = "${allData['name']},${allData['country']}";

    return (city: name,lon: lon,lat: lat);

  }

  //second time
  Future<void> fetchData(String city) async {
    setState(() {
      isLoading = true;
      error = null;
    });
    try{
      final geoData = await geoLocation(city);

      Uri uri = Uri.parse(
          "https://api.open-meteo.com/v1/forecast?latitude=${geoData.lat}&longitude=${geoData.lon}&daily=temperature_2m_max,temperature_2m_min,sunset,sunrise&hourly=temperature_2m,weather_code,wind_speed_10m&current=temperature_2m,weather_code,wind_speed_10m&timezone=auto");

      final response = await http.get(uri);
      debugMode(response);
      if(response.statusCode != 200) throw Exception("weather relaod failed ${response.statusCode} ");
      final decodedData = jsonDecode(response.body);


      //current weather data
      final currentWeather = decodedData['current'] as Map<String,dynamic>;
      final cTemp = currentWeather['temperature_2m'] as double;
      final cWindSpeed = currentWeather['wind_speed_10m'] as double;
      final wCode = currentWeather['weather_code'] as int;
      //  final wText = currentWeather['weather_code'].toString();

      //hourley weather deta
      final hourlyWeather = decodedData['hourly'] as Map<String,dynamic>;
      final hTimes = List<String>.from(hourlyWeather['time'] as List);
      final hTemp  = List<double>.from(hourlyWeather['temperature_2m'] as List);
      final hCodes = List<int>.from(hourlyWeather['weather_code'] as List);

      final outHourly = <_Hourly> [];

      for(var i =0; i< hTimes.length;i++){
        outHourly.add(
          _Hourly(time: DateTime.parse(hTimes[i]), temp: (hTemp[i].toDouble()), code: (hCodes[i].toInt())),
        );

        setState(() {
          resolvedCity = geoData.city;
          _cTemp = cTemp;
          _cWindKph = cWindSpeed;
          _wCode = wCode;
          _wText = _codeToText(wCode);
          hourlies = outHourly;
        });
      }

    }catch(e){
      print(e.toString());
    }finally{
      setState(() {
        isLoading = false;
      });
    }
  }


  String _codeToText(int?c){
    if(c==0) return "--";
    if([1,2,3].contains(c)) return "Clear Sky";
    if([45,48].contains(c)) return "Mainly clear";
    if([51, 52, 53, 54, 55, 56, 57].contains(c)) return "Fog";
    if([61, 62, 63, 64, 65, 66, 67].contains(c)) return "Drizzle";
    if([71, 72, 73, 74, 75, 76, 77].contains(c)) return "Rain";
    if([80,81,82].contains(c)) return "Snow";
    if([85,86].contains(c)) return "Rain Showers";
    if(c==95) return "Thunderstorm";
    if(c==96) return "Thunderstorm Sky";
    return "Cloudy";
  }

  IconData _codeToIcon(int?c){
    if(c==0) return Icons.sunny;
    if([1,2,3].contains(c)) return Icons.cloud_outlined;
    if([45,48].contains(c)) return Icons.foggy;
    if([51, 52, 53, 54, 55, 56, 57].contains(c)) return Icons.grain_sharp;
    if([61, 62, 63, 64, 65, 66, 67].contains(c)) return Icons.water_drop;
    if([71, 72, 73, 74, 75, 76, 77].contains(c)) return Icons.ac_unit;
    if([80,81,82].contains(c)) return Icons.snowing;
    if([85,86].contains(c)) return Icons.deblur_outlined;
    if(c==95) return Icons.thunderstorm;
    if(c==96) return Icons.thunderstorm;
    return Icons.cloud;
  }




  @override
  void initState() {
    fetchData(searchCtrl.text);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: RefreshIndicator(
          onRefresh: () => fetchData(searchCtrl.text),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color.fromARGB(255, 14, 98, 167),
                  Colors.blue.shade300,
                  Colors.white,
                ],
              ),
            ),
            child: ListView(
              padding: EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchCtrl,
                        onSubmitted: (value) => fetchData(value),
                        style: TextStyle(
                          color: Colors.white,
                        ),
                        decoration: InputDecoration(
                          labelText: "Enter city name",
                          hintText: "City Name",
                          labelStyle: TextStyle(
                            color: Colors.white,
                          ),
                          border: OutlineInputBorder(
                            borderSide: BorderSide(color:Colors.white),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color:Colors.white),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color:Colors.white),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5,),
                    SizedBox(
                        height: 48,
                        child: FilledButton(
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                              backgroundColor: const Color.fromARGB(255, 36, 103, 158),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: isLoading ? null : ()=> fetchData(searchCtrl.text),
                            child: Text('Go'))),
                  ],
                ),
                const SizedBox(height: 10,),
                if(error != null)
                  Text(error!,style: TextStyle(color: Colors.red),),
                const SizedBox(height: 8,),
                Column(
                  children: [
                    Text("MY LOCATION",style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.grey[200],
                    ),),
                    Text(resolvedCity ?? 'Banaldesh',style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 30,
                    ),),
                  ],
                ),
                const SizedBox(height: 10,),
                if(_cTemp != null)...[
                  Center(
                    child: Text("${_cTemp!.toStringAsFixed(0)}°C",style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 73,
                      color: Colors.white,
                    ),),
                  ),
                ],
                if(_cWindKph != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text("Sunny conditions likely through today wind up to ${_cWindKph} km/h"),
                    ),
                  ),
                const SizedBox(height: 20,),
                if(hourlies.isNotEmpty)
                  Card(
                    color: Colors.grey[200],
                    child: SizedBox(
                      height: 100,
                      child: ListView.separated(
                        itemCount: hourlies.length,
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (context, index) => SizedBox(height: 12,),
                        separatorBuilder: (context, index) {
                          final h = hourlies[index];
                          final label = index == 0 ? "Now": h.time.hour.toString();
                          return Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(label),
                                Icon(_codeToIcon(h.code)),
                                Text("${h.temp.toStringAsFixed(0)}°C")
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                 ]
             ),
          ),
        )
    );
  }

  void debugMode(http.Response response,){
    debugPrint('status code ${response.statusCode},body ${response.body}');
  }
}


class _Hourly{
  final DateTime time;
  final double temp;
  final int code;

  _Hourly({required this.time, required this.temp,required this.code});
}

class _Daily{
  final DateTime time;
  final double minTemp;
  final double maxTemp;

  _Daily({required this.time, required this.minTemp, required this.maxTemp});
}