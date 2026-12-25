import 'package:callrec/api.dart';
import 'package:flutter_test/flutter_test.dart';

Recording rec(String key, {int type = 0, String name = '', String number = '', bool star = false}) => Recording({
      'key': key,
      'path': '/r/$key.m4a',
      'file': '$key.m4a',
      'startMs': 1798000000000,
      'durMs': 12000,
      'size': 1000,
      'number': number,
      'name': name,
      'type': type,
      'star': star,
    });

List<String> keys(List<Recording> l) => l.map((r) => r.key).toList();

void main() {
  final all = [
    rec('in1', type: 1, name: 'City Garage', number: '+372 555 1234'),
    rec('out1', type: 2, name: 'Anna', number: '5559876', star: true),
    rec('in2', type: 1, number: '5550000', star: true),
    rec('unknown', number: ''),
    rec('out2', type: 2, number: '+372 600 7000'),
  ];

  test('All shows every recording, also one whose direction is not known', () {
    expect(keys(filterRecordings(all)), ['in1', 'out1', 'in2', 'unknown', 'out2']);
  });

  test('Incoming shows only incoming calls', () {
    expect(keys(filterRecordings(all, direction: Direction.incoming)), ['in1', 'in2']);
  });

  test('Outgoing shows only outgoing calls', () {
    expect(keys(filterRecordings(all, direction: Direction.outgoing)), ['out1', 'out2']);
  });

  test('Starred narrows the chosen direction further', () {
    expect(keys(filterRecordings(all, direction: Direction.incoming, starredOnly: true)), ['in2']);
  });

  test('Search by name ignores upper and lower case', () {
    expect(keys(filterRecordings(all, query: 'city gar')), ['in1']);
  });

  test('Search by number ignores spaces on both sides', () {
    expect(keys(filterRecordings(all, query: '372 55 5')), ['in1']);
  });

  test('Search also keeps the calls in which the words were said', () {
    expect(keys(filterRecordings(all, query: 'invoice')), isEmpty);
    expect(keys(filterRecordings(all, query: 'invoice', said: {'out1'})), ['out1']);
    // What was said does not get past the direction that is chosen.
    expect(keys(filterRecordings(all, direction: Direction.incoming, query: 'invoice', said: {'out1'})), isEmpty);
  });

  test('Search inside a direction does not bring back the other direction', () {
    expect(keys(filterRecordings(all, direction: Direction.outgoing, query: '+372')), ['out2']);
  });
}
