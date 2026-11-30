typeDiagram
union OscArgument { OscInt { whole: Int } OscFloat { real: Float } OscText { text: String } OscBlob { bytes: List<Int> } }
type OscMessage { address: String arguments: List<OscArgument> }
union OscPacket { OscSingle { message: OscMessage } OscBundle { seconds: Int fraction: Int elements: List<OscPacket> } }
type OscRead<T> { item: T next: Int }
