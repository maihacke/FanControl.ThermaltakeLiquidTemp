// Loads the plugin the way FanControl does and reads the sensor. Exit code 1 if a value is missing.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;
using FanControl.Plugins;
using FanControl.ThermaltakeLiquidTemp;

class Log : IPluginLogger { void IPluginLogger.Log(string m) { Console.WriteLine("LOG " + m); } }

class Container : IPluginSensorsContainer
{
    readonly List<IPluginControlSensor> controls = new List<IPluginControlSensor>();
    readonly List<IPluginSensor> fans = new List<IPluginSensor>(), temps = new List<IPluginSensor>();
    public List<IPluginControlSensor> ControlSensors { get { return controls; } }
    public List<IPluginSensor> FanSensors { get { return fans; } }
    public List<IPluginSensor> TempSensors { get { return temps; } }
}

class Harness
{
    static int Main()
    {
        var plugin = new ThermaltakeLiquidTempPlugin(new Log());
        int missing = 0;
        double worst = 0;
        // Two rounds, as FanControl does on a sensor refresh.
        for (int round = 0; round < 2; round++)
        {
            plugin.Initialize();
            var container = new Container();
            plugin.Load(container);
            var sensor = container.TempSensors[0];
            for (int i = 0; i < 10; i++)
            {
                var watch = Stopwatch.StartNew();
                sensor.Update();
                worst = Math.Max(worst, watch.Elapsed.TotalMilliseconds);
                if (sensor.Value == null) missing++;
                if (i % 5 == 0) Console.WriteLine("{0} = {1}", sensor.Id, sensor.Value);
                Thread.Sleep(1000);
            }
            plugin.Close();
        }
        Console.WriteLine("missing values: {0}, slowest Update: {1:F2} ms", missing, worst);
        return missing == 0 ? 0 : 1;
    }
}
