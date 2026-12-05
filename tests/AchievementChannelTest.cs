using System;
using System.Threading;
class AchievementChannelTest {
    static int Main(string[] args) {
        using(var channel=new AchievementChannel(error=>Console.Error.WriteLine(error))) {
            if(args.Length>0 && args[0]=="noop") return channel.Enabled?1:0;
            if(!channel.Enabled)return 2;
            Thread.Sleep(150);
            channel.Accept("MPATROL_ACH {\"t\":\"event\",\"name\":\"checkpoint_b\",\"frame\":1}");
            channel.Accept("MPATROL_ACH {\"t\":\"casual\",\"reason\":\"rewind\"}");
            channel.Accept("MPATROL_ACH {\"t\":\"save_loaded\",\"frame\":2}");
            channel.Accept("MPATROL_ACH {\"t\":\"lboard\",\"id\":1,\"value\":25000,\"frame\":3}");
            Thread.Sleep(250);
        }
        return 0;
    }
}
