package local.recorder.callrec;

interface IRecorder {
    void destroy() = 16777114;
    String status() = 1;
    void configure(String json) = 2;
    String selfCheck(boolean full) = 3;
}
