
import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/employee.dart';
import '../services/employee_service.dart';

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({super.key});

  @override
  State<EmployeeScreen> createState() =>
      _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  final service = EmployeeService();

  late Future<List<Employee>> employees; 
  bool loading = false; //This variable manages loading during POST, PUT and DELETE operations.

  @override
  void initState() { //automatically calls this method once when this state object is initialized.
    super.initState();
    employees = service.getEmployees(); //Calls the GET API method from the service class.
  }

//we do not want to wait inside initState() for the API response.
// We pass the Future to FutureBuilder, which monitors its completion and updates its UI.

  // Fetch latest employee data
  void refresh() {
    setState(() { //when refresh used at that time A custom method that we created to fetch employee data again.
      employees = service.getEmployees();
    });
  }

  // Error handling Converting errors into readable messages
  String errorMessage(Object e) { //method accept err object and conv to msg
    if (e is TimeoutException) {
      return 'Request timed out';
    }

    if (e is http.ClientException) {
      return 'Unable to connect to server';
    }

    if (e is FormatException || e is TypeError) {
      return 'Invalid server response';
    }

    return e.toString(); //If none of the above conditions match, return the original error as a String.
  }

  // Common error handling for POST, PUT and DELETE
  Future<void> performAction(
    Future<void> Function() action, //here we are accepting a function as a parameter.
  ) async {
    if (loading) return;

    setState(() => loading = true);

    try {
      await action(); //Executes the function that was passed as a parameter and waits for its completion.

      if (mounted) refresh();//If the operation succeeds, fetch the latest employee list.mounted checks whether this 
      //State object is still attached to the widget tree.

    } catch (e) {
      if (mounted) {
// Looks up the widget tree using the current context to Finds the nearest ScaffoldMessenger
        ScaffoldMessenger.of(context).showSnackBar(
 // .showSnackBar Tells that manager to Displays a temporary message
          SnackBar(content: Text(errorMessage(e))),
//Builds the actual banner widget and places a err text widget inside it 
        );
      }

    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // GET - View single employee
  void viewEmployee(int id) {
    final employee = service.getEmployee(id);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Employee Details'),

        content: FutureBuilder<Employee>( //FutureBuilder monitors the Future returned by getEmployee(id).
          future: employee,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(errorMessage(snapshot.error!));
            }

            if (snapshot.hasData) {
              return Text(
                'ID: ${snapshot.data!.id}\n'
                'Name: ${snapshot.data!.name}',
              );
            }

            return Center(
              heightFactor: 10,
              child: CircularProgressIndicator(),
            );
          },
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  // Common dialog for Add and Edit
  Future<void> employeeDialog([Employee? emp]) async {
    String name = emp?.name ?? '';

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          emp == null ? 'Add Employee' : 'Edit Employee',
        ),

        content: TextFormField(
          initialValue: name,
          decoration: InputDecoration(
            labelText: 'Employee Name',
          ),
          onChanged: (value) => name = value,
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),

          TextButton(
            onPressed: () {
              if (name.trim().isNotEmpty) { //trim() removes leading and trailing spaces.
                Navigator.pop(ctx, name.trim()); //Closes the dialog and returns the entered name.
                //Now the previously waiting statement: final result and result will hold the name 
              }
            },
            child: Text('Save'),
          ),
        ],
      ),
    );

    if (!mounted || result == null) return;//Stops the method if the screen no longer exists or the user cancelled the dialog.

    if (emp == null) {
      // POST
      await performAction(  //here whole add employee fun will passed to performAction method as a parameter.
        () => service.addEmployee(
          Employee(
            DateTime.now().millisecondsSinceEpoch %
                1000000000,   //Sends that object to the POST method.
                              // performAction() handles loading, errors and refreshing.
            result,
          ),
        ),
      );

    } else {
      // PUT
      await performAction(
        () => service.updateEmployee(
          Employee(emp.id, result),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Employee Management'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: loading ? null : refresh,
          ),
        ],
      ),

      body: FutureBuilder<List<Employee>>(
        future: employees,

        builder: (context, snapshot) {

          // Loading state
          if (loading ||
              snapshot.connectionState ==
                  ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(),
            );
          }

          // Error state
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorMessage(snapshot.error!)),

                  ElevatedButton(
                    onPressed: refresh,
                    child: Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // Success state
          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return Center(
              child: Text('No employees'),
            );
          }

          return ListView.builder(
            itemCount: data.length,

            itemBuilder: (context, index) {
              final emp = data[index];

              return ListTile(
                leading: Icon(Icons.person),
                title: Text(emp.name),
                subtitle: Text('ID: ${emp.id}'),

                // GET single employee
                onTap: () => viewEmployee(emp.id),

                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    // PUT
                    IconButton(
                      icon: Icon(Icons.edit),
                      onPressed: () => employeeDialog(emp),
                    ),

                    // DELETE
                    IconButton(
                      icon: Icon(Icons.delete),
                      onPressed: () => performAction(
                        () => service.deleteEmployee(emp.id),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),

      // POST
      floatingActionButton: FloatingActionButton(
        onPressed: loading ? null : () => employeeDialog(),
        child: Icon(Icons.add),
      ),
    );
  }
}
