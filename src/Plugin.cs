// FanControl.ThermaltakeLiquidTemp: liquid temperature of the Thermaltake TH V2 Ultra EX ARGB AIO.
// Builds on FanControl.TTTHXXXV2UltraExLT by Plopsi (MIT, see LICENSE and README, Credits).
// Written in C# 5 so it builds with the compiler that ships with Windows (see build.ps1).
using System;
using System.Diagnostics;
using System.Linq;
using System.Reflection;
using System.Threading;
using FanControl.Plugins;
using HidSharp;

[assembly: AssemblyTitle("FanControl.ThermaltakeLiquidTemp")]
[assembly: AssemblyVersion("0.1.0.0")]
[assembly: AssemblyFileVersion("0.1.0.0")]

namespace FanControl.ThermaltakeLiquidTemp
{
    public class ThermaltakeLiquidTempPlugin : IPlugin
    {
        private readonly IPluginLogger _logger;
        private LiquidTempReader _reader;

        public ThermaltakeLiquidTempPlugin(IPluginLogger logger)
        {
            _logger = logger;
        }

        // Name and sensor Id are stored in FanControl's configuration; do not change them.
        public string Name { get { return "Thermaltake THXXX V2 Ultra EX ARGB"; } }

        public void Initialize()
        {
            Close();
            _reader = new LiquidTempReader(_logger);
            _reader.Start();
        }

        public void Load(IPluginSensorsContainer container)
        {
            container.TempSensors.Add(new TempSensor(_reader));
        }

        public void Close()
        {
            if (_reader != null)
            {
                _reader.Stop();
                _reader = null;
            }
        }
    }

    internal class TempSensor : IPluginSensor
    {
        private readonly LiquidTempReader _reader;

        public TempSensor(LiquidTempReader reader)
        {
            _reader = reader;
        }

        public string Id { get { return "TTTHXXXV2ULTRAEXARGB_LiquidTempSensor"; } }
        public string Name { get { return "Liquid Temperature"; } }
        public float? Value { get; private set; }

        // Never touches the device, so it cannot stall FanControl's update loop.
        public void Update()
        {
            Value = _reader.Latest;
        }
    }

    internal class LiquidTempReader
    {
        private const int VendorId = 0x264A;
        private const int ProductId = 0x233C;
        private const int PollMs = 1000;
        private const int IoTimeoutMs = 500;
        private const int StaleMs = 10000;

        // Report ID 0, then the command. The reply repeats these five bytes, followed by
        // the temperature in 1/100 degrees Celsius, low byte first.
        private static readonly byte[] Request = { 0x00, 0x82, 0x01, 0x00, 0x80 };

        private readonly IPluginLogger _logger;
        private readonly ManualResetEvent _stop = new ManualResetEvent(false);
        private readonly object _lock = new object();
        private readonly Stopwatch _age = new Stopwatch();
        private float _value;
        private Thread _thread;
        private bool _failing;

        public LiquidTempReader(IPluginLogger logger)
        {
            _logger = logger;
        }

        public float? Latest
        {
            get
            {
                lock (_lock)
                {
                    if (_age.IsRunning && _age.ElapsedMilliseconds < StaleMs) return _value;
                    return null;
                }
            }
        }

        public void Start()
        {
            // First reading happens here so the sensor has a value as soon as it is loaded.
            Poll();
            _thread = new Thread(Run) { IsBackground = true, Name = "ThermaltakeLiquidTemp" };
            _thread.Start();
        }

        public void Stop()
        {
            _stop.Set();
            if (_thread != null) _thread.Join(3000);
        }

        private void Run()
        {
            while (!_stop.WaitOne(PollMs)) Poll();
        }

        private void Poll()
        {
            try
            {
                float value = ReadTemperature();
                lock (_lock)
                {
                    _value = value;
                    _age.Restart();
                }
                if (_failing) Log("readings resumed");
                _failing = false;
            }
            catch (Exception e)
            {
                // Log only the first failure of a series to keep log.txt small.
                if (!_failing) Log("reading failed: " + e.Message);
                _failing = true;
            }
        }

        // Opens the device anew on every poll. That starts with an empty input queue
        // (no backlog of old replies) and recovers from replug, sleep and USB resets.
        private static float ReadTemperature()
        {
            HidDevice device = DeviceList.Local.GetHidDevices(VendorId, ProductId)
                .FirstOrDefault(d => d.DevicePath.ToLowerInvariant().Contains("mi_00"));
            if (device == null) throw new InvalidOperationException("device not found");

            using (HidStream stream = device.Open())
            {
                stream.ReadTimeout = IoTimeoutMs;
                stream.WriteTimeout = IoTimeoutMs;

                byte[] request = new byte[device.GetMaxOutputReportLength()];
                Array.Copy(Request, request, Request.Length);
                stream.Write(request);

                // Other programs talk to the cooler too, so skip replies to their commands.
                byte[] reply = new byte[device.GetMaxInputReportLength()];
                Stopwatch waited = Stopwatch.StartNew();
                while (waited.ElapsedMilliseconds < IoTimeoutMs)
                {
                    int length = stream.Read(reply, 0, reply.Length);
                    if (length < Request.Length + 2 || !Request.SequenceEqual(reply.Take(Request.Length)))
                        continue;

                    float value = (reply[5] | reply[6] << 8) / 100f;
                    if (value > 0f && value < 100f) return value;
                }
            }
            throw new TimeoutException("no temperature reply from device");
        }

        private void Log(string message)
        {
            if (_logger != null) _logger.Log("ThermaltakeLiquidTemp: " + message);
        }
    }
}
