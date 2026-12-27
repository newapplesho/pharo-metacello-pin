"
`MPinScanner` signals me when it cannot parse a method. I am a notification: if nobody
handles me, the scanner skips the method and goes on.
"
Class {
	#name : #MPinUnparsableMethod,
	#superclass : #Notification,
	#category : #'MetacelloPin-Core-Errors'
}
