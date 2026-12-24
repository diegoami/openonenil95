"""Test calls for the segments 0000, 2306 and 2307: which routines the start calls, in which order and state."""

STUBS = {"System_Init": "", "Studio_Init": "", "Crt_Init": "", "InitHelpers": "", "InitGameFiles": "", "InitMatchPages": "",
         "OpenGame": ":b", "ShowHangOn": "", "SetUpNewGame": "", "StartManagers": "", "MainMenu": "", "ReserveMemory": "pw"}


def cases(world, rng, rounds):
    def case(name):
        return name, [], [], dict(devices=dict(end=True), stubs=True, answers=rng.randrange(1 << 30), df=rng.random() < 0.3)
    for _ in range(12):
        yield case("Program_Entry")
    yield case("ReserveRecords")
    yield case("EmptyUnit")
