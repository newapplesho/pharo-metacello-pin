"
I am a directory of Tonel or FileTree packages. My `sources` are all the baselines in it and
the directories below, or the directory itself if it is a FileTree class. A class counts if
its name starts with BaselineOf and its superclasses can lead to BaselineOf
(`MPinFileBaselineSource>>isBaselineClass`). Pinning and updating rewrite their files in place.
"
Class {
	#name : #MPinDirectoryProject,
	#superclass : #MPinProject,
	#instVars : [
		'directory'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #'instance creation' }
MPinDirectoryProject class >> on: aFileReference [

	^ self new
		  directory: aFileReference;
		  yourself
]

{ #category : #accessing }
MPinDirectoryProject >> directory [

	directory isDirectory ifFalse: [
		^ MPinError signal: 'not a directory: ' , directory fullName ].
	^ directory
]

{ #category : #accessing }
MPinDirectoryProject >> directory: aFileReference [

	directory := aFileReference
]

{ #category : #private }
MPinDirectoryProject >> filesIn: aFolder [
	"Answer the files and folders in aFolder and below. Skip hidden folders and pharo-local,
	where Iceberg keeps its clones of other projects when the image is in my directory."

	| folders |
	folders := aFolder directories reject: [ :each |
		           (each basename beginsWith: '.') or: [ each basename = 'pharo-local' ] ].
	^ aFolder files , folders , (folders flatCollect: [ :each | self filesIn: each ])
]

{ #category : #accessing }
MPinDirectoryProject >> sources [

	| files sources |
	files := ({ self directory } , (self filesIn: self directory)) sorted: [ :a :b | a fullName < b fullName ].
	sources := MPinFileBaselineSource formats flatCollect: [ :format |
		           (files select: [ :each | format canRead: each ]) collect: [ :each |
			           format on: each ] ].
	sources do: [ :each | each siblings: sources ].
	sources := sources select: [ :each | each isBaselineClass ].
	sources do: [ :each | each siblings: sources ].
	^ sources
]
