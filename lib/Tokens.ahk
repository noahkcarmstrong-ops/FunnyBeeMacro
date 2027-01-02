; Eyes for the field: finds tokens and measures how far the edges of the field are. The scans run as
; compiled C so a look takes a few milliseconds. The source is at the bottom of this file (gcc -O2, 64-bit).
global ScanCode := 0, EdgeCode := 0, TokenBrain := 0
global Tilt := 20, Geo := Buffer(32, 0), Lens := {}
LoadCode(text) {
    size := 0
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", 0, "uint*", &size, "ptr", 0, "ptr", 0)
    code := DllCall("GlobalAlloc", "uint", 0, "ptr", size, "ptr")
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", code, "uint*", &size, "ptr", 0, "ptr", 0)
    DllCall("VirtualProtect", "ptr", code, "ptr", size, "uint", 0x40, "uint*", 0)
    return code
}
LoadTokenCode() {
    global ScanCode, EdgeCode, TokenBrain
    try TokenBrain := LoadCode(FileRead(A_ScriptDir "\lib\tokens.txt"))   ; learned from real, labelled pictures
    catch
        Tell("lib\tokens.txt is missing. I'll farm, but I can't see tokens. Install again to fix it.")
    text := ""
    text .= "QVdEicBBVoPAA0FVQVRVV1ZTSIHsyAQAAEWFwEEPScBIiYwkEAUAAEiLtCQwBQAAiZQkGAUAAMH4AkSJhCQgBQAAQYnGRInIRImMJCgFAACDwANFhclB"
    text .= "jX4BQQ9JwYl8JFDB+AKJRCRgg8ABD6/HiceJhCSAAAAASJiNDD9Ii7wkMAUAAEiNFIUAAAAASMHgBEhjyUgDhCQwBQAASAHWSI08j0iJhCTYAAAAMcBI"
    text .= "iXwkQEgB10iJdCQ4SIl8JEhBg/j9fDxIi7wkMAUAAMcEhwAAAABIi3wkOMcEhwAAAABIi3wkQMcEhwAAAABIi3wkSMcEhwAAAABIg8ABQTnGfcSDvCQo"
    text .= "BQAAAw+OwAIAAEhjRCRQMe1FMdJIjQyFAAAAAEiLhCQwBQAASAHISIlEJBBIi0QkOEgByEiJRCQISItEJEBMjTwISItEJEhMjSwIi4QkGAUAAESNDIUA"
    text .= "AAAARI0EAIt8JFBIY8VBg8IBAf1Ii3wkEIO8JCAFAAADxwcAAAAASIt8JAjHBwAAAABBxwcAAAAAQcdFAAAAAAAPjgwCAABIweACSWPQRIlUJFgx20iL"
    text .= "tCQwBQAAiWwkZEUx20Ux5EiLvCQQBQAARIlMJGhIAcZEiUQkbEiJdCQwSIt0JDhIjTyXMdJIiUwkcEgBxkiJdCQoSIt0JEBIAcZIiXQkIEiLdCRISAHw"
    text .= "MfZIiUQkGOnsAAAAjUESRDnID40VAQAAQYH5wwAAAA+HDwEAAEGDxAG9AQAAALgBAAAAQYH6zQAAAH8mRTnIRInIQQ9NwDnID0zBPc0AAAAPn8BBg/p9"
    text .= "QQ+fwkUPttJEIdBBgfilAAAAD47tAAAAQYP5Xg+P4wAAAIP5Xg+WwUUxwA+2yUGJyUEJwUEBwwnoRAHOSIPHEEQJwAnISItMJDCD8AEBw4tEkQRIi0wk"
    text .= "EEQB4IlEkQRIi0wkKItEkQRIi0wkCEQB2IlEkQRIi0wkIItEkQRIi0wkGAHYQYlElwSLRJEEAfBBiUSVBEiDwgFBOdYPjpUAAACLTwhBicgPtsUPtslB"
    text .= "wegQQYnCQYnBRQ+2wEE5wEGNQBJFD07QQTnKRA9P0UQ5yA+M3/7//zHt6fr+//9BjUAtRDnID4w1DgAAQYPEAb0BAAAAQYH6zQAAAA+O5f7//7gBAAAA"
    text .= "gfmvAAAAD44iDgAAQYP4cg+PGA4AAEGDwTJFMcBBOclBicFBD5zAMclFCcHp/v7//0SLVCRYi2wkZESLTCRoRItEJGxIi0wkcItEJGBIAUwkEEkBz0kB"
    text .= "zUgBTCQIRQHIQTnCD4yU/f//i3wkYI0U/QAAAABIY8LB+h9IacAfhetRSMH4JSnQa9dcicFIY8LB+h9IacAfhetRSMH4JSnQQYnAOcEPjZENAACNBI0C"
    text .= "AAAARIl0JGREi1wkUEUx7Uhj0IuEJCgFAABMi6QkMAUAAMHoHwOEJCgFAADR+PfYSJhIjSwCi0QkYEiJbCRYSItsJECJw0QpwImEJKAAAAApy0iLhCRA"
    text .= "BQAAjXv/SGNIDExjUARMY0gQSItEJFhJD6/CSGnA6AMAAEiZSff5SI00CEiB/scAAAAPjkUBAABIi4QkQAUAAItAFESNgET9//+JRCQITWPASWnA6AMA"
    text .= "AEiZSPf+SImEJJgAAABIicZILbgLAABIPUhxAAAPhwMBAABIuM/3U+Olm8QgSQ+vyEj36UiJyEiJ8UjB+D9IwfoHSCnQSAHwSGnA6AMAAEiZSff6SIuU"
    text .= "JEgFAACJxityEIl0JGg5cggPj7gAAAA5cgwPjK8AAABLjQSJSI0EgEiZSPf5RGvAHomEJIQAAABBgfiXOgAAD44xEQAAa8gugfmnYQAAD44iEQAAQYHA"
    text .= "iBMAAIHBiBMAAElj0EHB+B9IadKti9toSMH6LEQpwkGJwEHB4ARBgcCIEwAASWPwQcH4H0hp9q2L22hIwf4sRCnGQbhZF7fRSQ+vyEjB6S1Ei3QkYI17"
    text .= "/0WJ90Ep30WJ+kEpykSJVCQIeA1GjQw5RTnxD4zfCwAASINEJFgEifs5vCSgAAAAD4Vp/v//i4QkKAUAAESLtCQoBQAAx4Qk9AAAAEYAAADHhCTUAAAA"
    text .= "AAAAAIPoAYmEJNAAAABFhe0PjncLAABIi5Qk2AAAADHARTHSQbn/////SInRDx9EAABEiwJFOdB+BkWJwkGJwYPAAUiDwhBEOeh15kSJlCTsAAAARYXJ"
    text .= "D4gxCwAAQo0EjQAAAABMi5wk2AAAAEUx0kiYSIPAAUiNFIUAAAAAQYscg0GLRBMIQYt0EwSJnCTgAAAAiYQk6AAAAGvAPom0JOQAAABMY8DB+B9NacAf"
    text .= "hetRScH4JUEpwEi4S1mGONbFbTRNY8BND6/ASffoScH4P0jB+gtBidFFKcFFMcAPH0QAAItBBItRCCnYKfIPr8APr9IB0EQ5yH48RTnCdDOLEUKNBJUA"
    text .= "AAAASJhBiRSDi3kESIPAAUiNFIUAAAAAQYk8g4tBCEGJRBMEi0EMQYlEEwhBg8IBQYPAAUiDwRBFOeh1oESJlCTwAAAAMdJMjawkQAEAAEyNpCRwAQAA"
    text .= "Zg8fRAAAx4QkFAEAAAAAAABIY8JEi4QkFAEAAEiNDMUAAAAASCnBSAHJQYP4DX85Zg8fRAAASGOEJBQBAABIAcjHhIRQAgAAAAAAAIuEJBQBAACDwAGJ"
    text .= "hCQUAQAAi4QkFAEAAIP4DX7NQcdElQAAAAAAQccElAAAAABIg8IBSIP6C3WCi4Qk4AAAALlD+f//RIuMJEABAABBuGMAAACLrCRwAQAAjQSFAgAAAIlE"
    text .= "JBCLhCTkAAAAjRyFAgAAAIuEJOgAAACNPIUAAAAAi4QkTAEAAImEJMAAAACLhCR8AQAAiYQkxAAAAIuEJEgBAACJhCS0AAAAi4QkeAEAAImEJLgAAACL"
    text .= "hCREAQAAiYQkrAAAAIuEJHQBAACJhCSkAAAAi4QkVAEAAIlEJFiLhCSEAQAAiUQkYIuEJFgBAACJRCQoi4QkiAEAAIlEJGSLhCRoAQAAiYQkkAAAAIuE"
    text .= "JJgBAACJhCSgAAAAi4QkZAEAAImEJIQAAACLhCSUAQAAiWwkOImEJIwAAACLhCRgAQAARIlMJDCJRCR4i4QkkAEAAMaEJJQAAAAAiYQkgAAAAIuEJFwB"
    text .= "AADGhCSIAAAAAIlEJGiLhCSMAQAAxkQkfACJRCRwi4QkIAUAAMZEJGwAg+gBxkQkSADGRCRQAMaEJMgAAAAAxoQksAAAAADGhCSoAAAAAMZEJEAAiUQk"
    text .= "GImcJMwAAABEiYwk+AAAAImsJPwAAABEibQkKAUAAEyJrCQAAQAATImkJAgBAAAPH0QAAInKifiJjCS8AAAAQQ+28MHqH0G6Q/n//wHK0foPr8JBiddM"
    text .= "Y+jB+B9Nae2JtfgUScH9LUEpxYuEJMwAAABBAcW4AAAAAEQPSOhED6/6idD32A9Iwj3zAQAAQQ+exD3bAAAAQA+exYH5Q/3//w+cRCQIgfm9AgAAD59E"
    text .= "JCA9XQEAAA+ehCSYAAAARDusJCgFAABED02sJNAAAABFMdtED6+sJBgFAADptgAAAA8fRAAATGPKAUwkMEKDhIxQAgAAAYNEJDgBxkQkQAE9nwAAAEEP"
    text .= "nsFFIOF0GUhj2gFMJFiDhJxoAwAAAYNEJGABRIhMJFA98wEAAEEPnsFBIOl0GUhj2gFMJCiDhJygAwAAAYNEJGQBRIhMJEg9XQEAAEQPtkwkCA+ewEEg"
    text .= "wQ+EMQIAAEhj0gFMJGiDhJTYAwAAAYNEJHABRIhMJGxBg8MBQYHClgAAAEGD+xgPhCsEAABBD7bwRInQifmLXCQQwegfRAHQ0fgPr8hIY9HB+R9IadKJ"
    text .= "tfgUSMH6LSnKuQAAAAAB2kiLnCQQBQAAD0jRO5QkIAUAAA9NVCQYRAHqSGPSixSTidEPtt4PttLB6RBBidlBidgPtsk52UQPTclBOdFED0zKgfvDAAAA"
    text .= "dhiNWS1BOdh+EI1aLUE52A+PzAIAAA8fQACNWRJBOdh+DI1aEkE52A+PFAIAAEGD+TYPjvIBAABEOcFEicNFic4PTtk50w9P2kEp3kGD+V5/CkGD/icP"
    text .= "jiYCAABBg/4ZD57DQYH5lQAAAH8IhNsPhVYCAABBgfnMAAAAfwiE2w+FbQIAAEGB+esAAAB/CITbD4X0AgAAQYP+Ew+OAgMAAIP5fQ+GqQEAAERryT5B"
    text .= "a9hkRDnLD46YAQAAa9pkQTnZD46MAQAARDnBD40TBQAAQYH4lgAAAH4UgfqWAAAAfgyB+ZUAAAAPhuYEAABBg8AeRDnBD46xBAAAZg8fhAAAAAAAg8Ie"
    text .= "OdEPn8JBD5/AD7bSR41EAAuNVBILDx+EAAAAAAAxyUWF23QHMck51g+VwUGJwYnDRA+vyEUB+ffbD0nDQYH5j34AAA+OjP3//0GB+T/6AQAPj5cAAABM"
    text .= "Y8oBjCSsAAAAQoOEjIgCAAABg4QkpAAAAAHGhCSoAAAAAelx/f//Dx+AAAAAACJEJCB1QkGB+t/8//8PnMAihCSYAAAAD4R7CQAASGPSAYwkhAAAAIOE"
    text .= "lEgEAAABg4QkjAAAAAGIhCSIAAAA6aX9//8PH0QAAEhj0gFMJHiDhJQQBAAAAYOEJIAAAAABiEQkfOmA/f//QYH5D3MEAA+PkwAAAExjygGMJLQAAABC"
    text .= "g4SMwAIAAAGDhCS4AAAAAcaEJLAAAAAB6c38//8PHwBBuAIAAAC6AgAAAOno/v//Dx+EAAAAAABFMcAx0unW/v//Zg8fRAAAgfmWAAAAD46kAAAAQYP4"
    text .= "Yw+PmgAAAIP6Yw+Hkf7//0G4CQAAALoJAAAA6aH+//+QQbgDAAAAugMAAADpkP7//0GB+f/oBwAPj7sAAABMY8oBjCTAAAAAQoOEjPgCAAABg4QkxAAA"
    text .= "AAHGhCTIAAAAAekt/P//Dx8AQbgEAAAAugQAAADpSP7//w8fhAAAAAAAQbgBAAAAugEAAADpMP7//0G4BQAAALoFAAAA6SD+//+B+qUAAAAPjsH9//+B"
    text .= "+YEAAAAPj7X9//9FjUgjRDnKD4+bAgAAQYH4lgAAAA+GdgIAAIH5lgAAAEUZwEH30EGDwAyB+ZYAAAAZ0vfSg8IM6cz9//8PH0AAQYH5D1wMAA+Pjfv/"
    text .= "/0xjygGMJFABAABCg4SMMAMAAAGDhCSAAQAAAelt+///Dx8AQbgGAAAAugYAAADpiP3//w8fhAAAAAAAQbgHAAAAugcAAADpcP3//4uMJLwAAACBwZYA"
    text .= "AACB+VMHAAAPhV/6//+AvCSUAAAAAIucJMwAAABEi4wk+AAAAIusJPwAAABEi7QkKAUAAEyLrCQAAQAATIukJAgBAAB0HIuEJKAAAACJhCSYAQAAi4Qk"
    text .= "kAAAAImEJGgBAACAvCSIAAAAAHQci4QkjAAAAImEJJQBAACLhCSEAAAAiYQkZAEAAIB8JHwAdBmLhCSAAAAAiYQkkAEAAItEJHiJhCRgAQAAgHwkbAB0"
    text .= "FotEJHCJhCSMAQAAi0QkaImEJFwBAACAfCRIAHQWi0QkZImEJIgBAACLRCQoiYQkWAEAAIB8JFAAdBaLRCRgiYQkhAEAAItEJFiJhCRUAQAAgLwkyAAA"
    text .= "AAB0HIuEJMQAAACJhCR8AQAAi4QkwAAAAImEJEwBAACAvCSwAAAAAHQci4QkuAAAAImEJHgBAACLhCS0AAAAiYQkSAEAAIC8JKgAAAAAdByLhCSkAAAA"
    text .= "iYQkdAEAAIuEJKwAAACJhCREAQAAgHwkQAAPRWwkOEyNvCR0AQAARA9FTCQwTI2cJFACAAAx9kyNlCSgAQAAQYnoDx+AAAAAADHJZg8fRAAAQYsUi4nQ"
    text .= "weAIKdCZQff4QYgECkiDwQFIg/kOdeODxg5Jg8M4SYPCDoH+mgAAAA+EwQUAAEWLB0mDxwTruw8fAEG4CwAAALoLAAAA6Wj7//8PH4QAAAAAAEG4CgAA"
    text .= "ALoKAAAA6VD7//9BuAwAAAC6DAAAAOlA+///QbgIAAAAuggAAADpMPv//41BLTHtRDnIQA+dxUEB7OnA8f//QYnBMclFMcDp9PD//8eEJNQAAAAAAAAA"
    text .= "i4Qk1AAAAEiBxMgEAABbXl9dQVxBXUFeQV/DacCWAAAATGPAwfgfTWnArYvbaEnB+CxBKcCNRBIBRTn4RQ9Px0E52EWJwkSNRDYBRA9N1w+vwImEJIgA"
    text .= "AACNBAmNWP+DwAEPr8BED6/DiUQkEItEJGREiYQkjAAAACnIjVj/iZwkkAAAADnZD42v8///i5wkIAUAAEUPr8uJvCTMAAAARImcJMgAAACNBFtEjQSD"
    text .= "RIlMJCBFAdlJY8BBwfgfRIlMJDBBiclIacAfhetRSMH4JUQpwERrw12JRCRsSWPAQcH4H0hpwB+F61FIwfglRCnARY1HAYlEJHBCjQQCicNEifgp0EEP"
    text .= "r9tBicaLRCQIRQ+v84PAAUEPr8OJhCSUAAAARCnYiUQkKEONRBIBiUQkeEONBAJBicCLhCQgBQAARQ+vw0SJRCR8RYn4RSnQRQ+vw0yLXCRIRIlEJAhE"
    text .= "i4QkIAUAAEHB6B9EAcDR+PfYRI1EiAKNQgFEiUQkQESNBAMp00SJhCSoAAAARY0EBkEp1otUJDCJnCSwAAAAi1wkKI1BAQHCRIm0JLQAAABEjXYBAcOL"
    text .= "RCQgRImEJKwAAABEibQkuAAAAEQB8ImUJLwAAACJnCTAAAAAiYQkxAAAAEKNBI0AAAAAOUQkbA+NxgIAADlEJHAPjrwCAABIi7wkmAAAAEhjRCRASA+v"
    text .= "x0iLvCRABQAATGNHEEiLvCRIBQAASGnA6AMAAEiZSff4SGMXSDnCD49/AgAASGNXBEg5wg+McgIAAEgFgwMAAEg9BgcAAHcUi0QkaAWDAwAAPV4JAAAP"
    text .= "hlACAACLvCSsAAAAi4QkqAAAAEKNFA9EAciLvCSwAAAASGPSSJiLRIUAK0SVAEKNFA+LvCS0AAAASGPSK0SVAEKNFA9IY9IDRJUAacDoAwAAmfe8JIgA"
    text .= "AABBicCLhCS8AAAARo00CIuEJMAAAABNY/ZCjRwIi0QkMEhj2ynIRAHISGPQi0QkKEiJVCQYKchEAchIY/hDiwS0QSsEnEErBJRBAwS8acDoAwAAmfd8"
    text .= "JBBIi1QkOIlEJFBCiwSyKwSaSInTSItUJBgrBJMDBLtpwOgDAACLfCRQmfd8JBBEjTQHi4QkxAAAAIu8JJQAAACLnCS4AAAARAHIjRQfSJgp90QByotE"
    text .= "hQBIY9IrRJUAi1QkICnyRAHKSGPSK0SVAIn6RAHKSGPSA0SVAGnA6AMAAJn3vCSMAAAAjVjORDnDQQ9M2EGD/mMPj0oBAABBgfjIAAAAD449AQAAuNAC"
    text .= "AABEKfA5ww9M2It8JGREicpHjQQKuAAAAABEKdIPSNBEOcdDjUQKAQ9Ox4t8JHhBicBBKdBED6/Hi3wkfESNNAdEiUQkGESLRCQITWP2RAHATGPAjQQX"
    text .= "SGP4i0QkCEiJfCRQAcJDiwSzQysEg0hj+kiLVCRQQSsEk0EDBLtrwGSZ93wkGEiLVCRQiYQkpAAAAEOLBLRDKwSEQSsElEEDBLyLvCSkAAAAa8Bkmfd8"
    text .= "JBiD/xF+RIP4Cn4/AceD/zR+OEQ5rCSAAAAAfi5Ii7wk2AAAAEKNBK0AAAAAQYPFAUiYSI0Eh4u8JIQAAACJGESJSAREiXgIiXgMi4QkkAAAAEGDwQGD"
    text .= "RCRABEE5wQ+FD/3//0SLnCTIAAAAi7wkzAAAAOlZ7///vgEAAAC6AgAAALkDAAAA6R3v//+B+2wCAAB+t+nD/v//QYH6IQMAAA+fwCKEJJgAAAAPhDn0"
    text .= "//9IY9IBjCSQAAAAg4SUgAQAAAGDhCSgAAAAAYiEJJQAAADpE/T//zHJTI2EJDoCAADrEA8fgAAAAABFi0yNAEGLLIxEicjB4AhEKciZ9/1BiAQISIPB"
    text .= "AUiD+Qt13YuEJFgFAACFwA+FEwEAAMeEJBwBAAAAAAAAi4QkHAEAAIP4Bn8wSGOEJBwBAADHhIQgAQAAAAAAAIuEJBwBAACDwAGJhCQcAQAAi4QkHAEA"
    text .= "AIP4Bn7QSIuEJFAFAABFMcBED7cQRA+3WAJIjUgERYXSdHQPtlECRA+3CUiNQQKA+v91IeszDx+AAAAAAA+3QAKNBECNRAACSJhIAcgPthCA+v90FA+2"
    text .= "vBSgAQAAQDh4AXPaD7dABOvYD7ZQAQGUJCABAABBg8ABD7ZQAg+2QAMBhJQgAQAAQ41ESQFImEiNDEFFOcJ1jGuEJCABAABkRInRweEIRCnRmff5QYnB"
    text .= "QTnDD47JAAAAg6wk9AAAAAEPhHT5//9Ei6wk8AAAAOnn7f//x4QkGAEAAAAAAACLhCQYAQAAaYwk1AAAAKUAAABMi4QkYAUAAD2kAAAAfz5IY5QkGAEA"
    text .= "AIuEJBgBAAAPtpQUoAEAAAHISJhBiBQAi4QkGAEAAIPAAYmEJBgBAACLhCQYAQAAPaQAAAB+wou0JNQAAABIi4wkOAUAAI0EtkiYSI0EgYtMJBCJeAiL"
    text .= "vCTsAAAAiQiJWATHQAwAAAAAiXgQjUYBiYQk1AAAAOk3////uAIAAAC6AQAAAEyNhCQgAQAASGPKi7yMIAEAAEE5PIAPT9BIg8ABSIP4B3Xli7wk1AAA"
    text .= "AIP/Tw+P+v7//0iLtCQ4BQAAjQS/SJhIjQSGi7Qk4AAAAIlQDIkwi7Qk5AAAAESJSBCJcASLtCToAAAAjQz2RI0EjYgTAABJY8hBwfgfSGnJrYvbaEjB"
    text .= "+SxEKcGJSAiNRwGJhCTUAAAA6Zb+//8="
    ScanCode := LoadCode(text), text := ""
    text .= "8w8e+kFXidBBjVEDQVZBVUmJzUFUVVdWQY1wA1NIgexIBQAARYXAQQ9J8ESJhCSgBQAATIu8JLAFAABEiYwkqAUAAMH+AkWFyUEPSdGNXgGJXCRASWPZ"
    text .= "wfoCSImcJIAAAABBidZBg/j9fE6J8UHHBwAAAAC6AQAAAIPhAYP+AXw4hcl0G0HHBJcAAAAAugIAAACD/gJ8ImYPH4QAAAAAAEHHBJcAAAAAQcdElwQA"
    text .= "AAAASIPCAjnWfeeDvCSoBQAAAw+OIwEAAEhjVCRAMe1FMeRNielEjQSFAAAAAAHASMHiAkmNHBdIidFEicIPH0AAi3wkQEGDxAFMY8XHAwAAAAAB/YO8"
    text .= "JKAFAAADD47LAAAATGPQT40sh0SJJCRFMcCJbCQIT40UkUUx24lEJBDrI4P9cHR7QYPDAUOLRIUESYPCEEQB2EKJRIMESYPAAUQ5xn59QYtCCInHD7bs"
    text .= "D7bAwe8QQA+2/zn4D0zHRI1gEkE57Hy8RI1l0kGD/EF3u0SNYAdBOex9skGJ7EEpxEFrxGREa+UORDngfp+Dxw4xwDnvD5zAQQHD65APH4AAAAAAKcUx"
    text .= "wGvtZIH9YBIAAA+fwEEBw+lx////Dx+EAAAAAABEiyQki2wkCItEJBBIAcsB0EU59A+MBv///0jHRCQwAAAAAIuMJKAFAABJvs/3U+Olm8QgSMeEJKgA"
    text .= "AAAAAAAAwekfA4wkoAUAANH5SGPBSIlEJAiLhCSoBQAAwegfA4QkqAUAANH4SJhIiUQkEEiLhCSAAAAASYnAScHgBEkpwEi4wwDNWMIi54FJweACSffo"
    text .= "jYHy/v//gcGGAQAASJhIiUQkYEhjwUiJhCSIAAAAi4QkoAUAAEwBwknB+D9IwfoJg+gETCnCSJhIiVQkUEiJRCQ4i4QkqAUAAIPoBEiYSIlEJEiLhCSg"
    text .= "BQAALb4AAABImEiJRCRoSItEJDAx28cEJJDo///HhCSkAAAAAAAAAIP4A4lEJCiJwceEJJgAAAAAAAAAD5XDg8MCg/gBiVwkcEEPn8APHwCLBCQ9Mfj/"
    text .= "/w+MEgUAAEWEwA+ECQUAAD3PBwAAD44OCQAAg4QkpAAAAAEx7UUx7YuEJKgFAADHRCQYAAAAAEiLnCTABQAALZUAAADHRCQgAAAAAEiYx0QkXAAAAABI"
    text .= "iUQkeIuEJKgFAADHRCR0/////4PobYmMJJwAAABImESIhCSjAAAASImEJJAAAADpiQEAAGYPH0QAAEhjhCSgBQAATDnAfktJgft8AQAAfg1Jgfo5AgAA"
    text .= "D441CAAAi4QkoAUAAC1oAQAASJhMOch9IouEJKgFAACD6E9ImEw52H0RTDmUJIAAAAAPjwMIAAAPHwBJwfgCSY1JA0mNUgNNhclJD0nJSMH5Ak2F0kkP"
    text .= "SdJNjVMDichIwfoCTYXbTQ9J00WNWAFJwfoCRYnRQTnLD4y1AwAAQY1AAjH2uQIAAABEOdIPjZEDAABBKdJBD6/KQYP6BUEPn8NBIfOLdCRARA+vzg+v"
    text .= "1kWNFAFFAcEB0EQBwk1j0k1jyUhj0kiYR4sUl0UrFIdHKxSPRQMUl2vRXEVr0mRBOdJ+CUWE2w+FYQgAAESJ0It8JCCZ9/m5DQAAAEGJwoP/A34ki0Qk"
    text .= "XJn3/2vALT13BQAAfhNIY8jB+B9IackfhetRSMH5JSnBRDnRD410AgAAQYP9AX4Sg0QkGAGLRCQYg/gCD4VkAgAARAFUJFxFMe2DRCQgAYlsJHTHRCQY"
    text .= "AAAAAIHF9AEAAIN8JCgBD47SAgAASIN8JDACD4SmBgAAgf0oIwAAD4+yBgAAiemLNCT32UxjUwRIY8lNidBMD6/RTInQScH6P0n37khjA0jB+gdMKdJF"
    text .= "icJBweofTI0MAkUBwkyJz0HR+k1j0kwp100BykiB/88HAAAPjl8GAABMY1sQge70AQAASIHB9AEAAEhj9kkPr/NIifBImUn3+UmJxEn37klpw+gDAABJ"
    text .= "wfw/SMH6B0gB8EmJ0EiZTSngTGNjCEn3+UiJxkn37kiLRCQISMH+P0jB+gdIKfJIY3MMTI0MAkgPr85IafboAwAASInISffuSInISMH4P0jB+gdIKdBM"
    text .= "AeBJD6/DSJlJ9/pJicJJ9+5Jwfo/SMH6B0wp0kyLVCQQSQHSSCnxSIt0JBBIichIwfk/SffuSMH6B0gp0UwB4UkPr8tIichImUj3/0iJwUn37kiLRCQI"
    text .= "SMH5P0jB+gdIKcpMjRwySQHAD4hrBQAATDlMJDgPjmAFAABMOVwkSA+OVQUAAEw5VCRQD49KBQAATYXJD5/ASYH4BQEAAA+P/wAAAITAD4T3AAAATYXb"
    text .= "fg1JgfoCAgAAD44dBQAATDlcJHh9Dkw5lCSAAAAAD48IBQAATDlMJGB9KUw5hCSIAAAAfh9MOZwkkAAAAH0VTDmUJIAAAAAPj98EAAAPH4AAAAAATDlM"
    text .= "JGgPjHX8//+LhCSgBQAALWgBAABImEw5yA+Ntvz//0hjhCSgBQAATDnAD4+D/P//6aD8//8PH4QAAAAAAMdEJBgAAAAAQYPFAUQ5bCRwD4Wm/f//i3Qk"
    text .= "dIX2D4ia/f//i7wkmAAAAIP/Rw+Piv3//0hjx4m0hMAAAACLtCSkAAAAibSE4AEAAI1HAYmEJJgAAADpY/3//2YPH0QAAEmB+DUBAAAPjyP///+EwA+E"
    text .= "G////+kB////Zg8fRAAARI1KAUUx2+l1/P//Dx9AAEQpwYP5BUAPn8bpR/z//5CB/WhCAAAPj+wDAACJ7osMJPfeSIN8JDAAD0T16Sz9//8PH4AAAAAA"
    text .= "g3wkKAEPj/f6//+BPCSIEwAAD47q+v//i4QkmAAAAIXAD47dAwAASGPYSGPBTIm8JLAFAABFMeRIjQTASI20JMAAAABIweMCTIu8JKgAAABIweAETI0s"
    text .= "HkiJRCQYDx8Aiz4x0jHAMclBup+GAQC9/////0UxyWaQRIucFMAAAABFidhBKfhBgcD0AQAAQYH46AMAAHclRIuEFOABAABBOeh0GEGDwQFEAdhFOdpE"
    text .= "icVFD0/TRDnZQQ9My0iDwgRIOdN1tJlB9/lFheR+donKTWPEMe1EKdJPjQRAidfB7x8B10iNlCQAAwAA0f9MAfqJPCROjRyCZpBEiwJEiccpx4H/vAIA"
    text .= "AH8oicdEKceB/7wCAAB/G0Q5SgR9DIs8JIkCRIlKBIl6CL0BAAAADx9AAEiDwgxJOdN1v4XtdUVBg/wLfz+LfCRwQTn5fDZJY9RIi3wkGEQp0UGDxAFI"
    text .= "jRRSSI0Ul4mEFAADAACJyMHoH0SJjBQEAwAAAcjR+ImEFAgDAABIg8YESTn1D4XR/v//TIu8JLAFAABIi0QkMEiBhCSoAAAAkAAAAESJpISwAAAASIPA"
    text .= "AUiJRCQwSIuEJKgAAABIPUACAAAPhdL4//9IjYQkkAMAAEiNjCQAAwAASMdEJBAAAAAASIusJLgFAABIiQQkSMfAcP///0iNnCSwAAAASCnISIlMJEBI"
    text .= "iUQkOEiJXCQwSItcJBBIi7QkwAUAAEG+/////0G//////4nZidhIi5wkwAUAANH5jVEGSGPSixyTugcAAAApykhj0olcJBiLFJaF2w+F6QIAAItMJBgp"
    text .= "0YH5uAsAAH4IhdIPhZ4EAABFMdtIixwkRI0MQEiLRCQ4i3wkGESJdCQYSI0MGEiLRCQQRIn7hf8PlEQkIEmJwkiDwAJIiUQkCE1j4kWF2w+FZgEAAEaL"
    text .= "rJSwAAAASWPBRYXtD44DAgAASI2EJAADAABFMcBEjb/cBQAASI0UCEljxUiNBEBMjTSCSInQ6xsPH4QAAAAAAItwBEE58EQPTMZIg8AMSTnGdBKF/3Tp"
    text .= "RDk4fuRIg8AMSTnGdfKAfCQgAUiJTCRIvv////9Ejb/cBQAARRn2McBBg+b+QYPGB0UPr/BNY8RPjQTAScHgBEyJRCQo6ylIi0wkKExjxk+NBEBOjQSB"
    text .= "QouMBAADAAA5Cg9P8IPAAUiDwgxEOeh0K4X/dAVEOTp/60SLQgRHjQSARQHARTnGf9uF9nm6icaDwAFIg8IMRDnoddVIi0wkSOt3Dx+AAAAAAIH9wF0A"
    text .= "AH8QizQkienpW/n//2YPH0QAAEQPtoQkowAAAIuMJJwAAACBBCToAwAAiwQkPVgbAAAPhev2//+LhCSYAAAAhcAPjyP8//9FMeTpi/3//w8fQACBBCTo"
    text .= "AwAA6cT2//+LdCQYRDlUJBAPRPNJY8FMjUSFAEiNVIUEhfYPiJAAAABIY/ZPjSTkScHkBEiNNHZJjTS0RIukNAADAABFiSBEi4Q0BAMAAESJAouUNAgD"
    text .= "AACJVIUISYPCAUGDwQNIgcGQAAAATDlUJAgPhR/+//9Ig0QkMAhIgUQkQCABAABIgQQkIAEAAEiDfCQIBEjHRCQQAgAAAA+FXP3//0iBxEgFAAAxwFte"
    text .= "X11BXEFdQV5BX8PHRIUAAAAAADHSx0SFBAAAAADrjItcJHSLtCSYAAAARA+2hCSjAAAAi4wknAAAAInY99DB6B+D/kcPnsKEwg+Ez/7//4tEJHBBOcUP"
    text .= "jcL+//9IY8aJnITAAAAAi5wkpAAAAImchOABAACNRgGJhCSYAAAA6Zv+//9Ii1wkMIsbiVwkCIXbD47QAQAAg3wkEAFIi1wkMIlEJChFGe2JVCRIRTHk"
    text .= "RTHbQYPlAkiJrCS4BQAAi3MEQYPFAkyLRCRAi2wkGESJbCQgDx9AAIX2fmxBi1gEQYs4SIsUJIP7A0EPn8UxyesRZg8fRAAAg8EBSIPCDDnxdEWLAkSL"
    text .= "SgQB+EaNFAsp6AUUBQAAPSgKAAB320U52g+fwESE6HTQi0QkIEE5wUUPTdpED03xRQ9N/IPBAUiDwgw58XW9ZpCLRCQIQYPEAUmDwAxBOcQPhXv///+L"
    text .= "RCQoi1QkSEiLrCS4BQAARYXbD4U//P//i1wkGInRKdmB+bgLAAAPjhL8//9Ii1wkMIN8JBABiUQkSEyLVCRAi3sEGdtFMe1FMduD4wKDwwSJXCQoSInr"
    text .= "Dx8Ahf9+c0GLcgRBiypMiVQkIEiLDCSD/gVBD5/ERTHA6w1Bg8ABSIPBDEE5+HRFiwFEi0kEAehGjRQOKdAFFAUAAD0oCgAAd9lFOdoPn8BEhOB0zotE"
    text .= "JChBOcFFD03aRQ9N8EUPTf1Bg8ABSIPBDEE5+HW7TItUJCCLRCQIQYPFAUmDwgxBOcUPhXT///+LRCRISInd6WX7//9Ii1wkMIsbiVwkCIXbD48n////"
    text .= "6Ur7//+LXCQYidFFMdsp2YH5uAsAAA+OHfv//+kx+///"
    EdgeCode := LoadCode(text)
}
; Where the camera is, in tiles, zoomed all the way out: it circles CamFar tiles around your head.
; Measured from the flower grid in real pictures, and kept exact by the known width of the field.
global CamFar := 14.6, CAM_FAR := 14.6, CAM_MOST := 15.2       ; all the way out is as far as it goes, walls only push it closer
SetGeometry(at := 0) {                   ; at: when the picture was made, for hopping
    a := Tilt * 0.0174533, c1 := Cos(a), s1 := Sin(a), up := 0.9 + CamFar * s1 + (at ? HopHeight(at) : 0), back := CamFar * c1
    Lens.c := c1, Lens.s := s1, Lens.up := up, Lens.hop := at ? HopHeight(at) : 0, Lens.back := back, Lens.f := windowHeight * 0.71407
    long1 := Here ? 2 * Here.long - (Here.HasProp("shade") ? Here.shade : 0) : 0, wide1 := Here ? 2 * Here.wide : 0      ; 0: size not known yet
    for v in [back * c1 + up * s1, c1, up * c1 - back * s1, s1, Lens.f, up, wide1, long1]
        NumPut("int", Round(v * 1000), Geo, (A_Index - 1) * 4)
}
; Screen position to tiles from you and back. high = tiles above the ground.
ToField(x, y, high := 0) {
    yn := (y - windowHeight / 2) / Lens.f, z := (Lens.up - high) / Max(0.12, Lens.s + yn * Lens.c)
    return {side: (x - windowWidth / 2) / Lens.f * z, ahead: (z - (Lens.up - high) * Lens.s) / Lens.c - Lens.back}
}
ToScreen(side, ahead) {
    d := Lens.back + ahead, z := Max(1, d * Lens.c + Lens.up * Lens.s)
    return [Round(windowWidth / 2 + Lens.f * side / z), Round(windowHeight / 2 + Lens.f * (Lens.up * Lens.c - d * Lens.s) / z)]
}
; The flowers stand exactly one tile apart, everywhere. Laying that grid over the picture tells how far the camera is and
; where you stand between two flowers, to about a tenth of a tile, in every look and without any edge in sight.
; The edges only have to say which flower it is.
global GridCode := 0, GridAt := -99999, GridFit := 0
GridLock(scan0, stride, &x, &y) {
    global GridCode, GridAt, GridFit, CamFar, PosX, PosY
    static tab := Buffer(16384), k := Buffer(128), at := Buffer(512), out := Buffer(1280), weak := 0
    if !GridCode {
        loop 1024
            NumPut("double", Cos((A_Index - 1) * 6.283185307 / 1024), tab, (A_Index - 1) * 8), NumPut("double", Sin((A_Index - 1) * 6.283185307 / 1024), tab, 8192 + (A_Index - 1) * 8)
        LoadGridCode()
    }
    if (Tilt < 35)
        return
    far := []
    if Hopping {                        ; the distance stays the same, but how high are we right now? (braces: a for can have its own else)
        for d in [-1.4, -0.7, 0, 0.7, 1.4]
            far.Push([CamFar, Max(0, Lens.hop + d)])
    } else if (weak >= 3 && Mod(weak, 3) = 0) {     ; lost it: a wall can push the camera in, so try every distance
        loop 27
            far.Push([4.4 + A_Index * 0.4, 0])
    } else {
        for d in [-0.5, -0.25, 0, 0.25, 0.5]
            far.Push([Min(CAM_MOST, CamFar + d), 0])
    }
    for i, v in [windowWidth / 2, windowHeight / 2, Lens.f, Lens.c, Lens.s, 0, 1, -7, 0.14, 100, -5, 79, 1024, 5]
        NumPut("double", v, k, (i - 1) * 8)
    for i, v in far
        NumPut("double", 0.9 + v[1] * Lens.s + v[2], "double", v[1] * Lens.c, at, (i - 1) * 16)
    DllCall(GridCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "ptr", tab, "ptr", k, "ptr", at, "int", far.Length, "ptr", out, "int")
    best := 0, top := 0, fits := []
    for i, v in far {
        o := (i - 1) * 40, v1 := NumGet(out, o, "double"), v2 := NumGet(out, o + 8, "double"), v3 := NumGet(out, o + 16, "double"), v4 := NumGet(out, o + 24, "double")
        side := (v1 ** 2 + v2 ** 2) * 10000, ahead := (v3 ** 2 + v4 ** 2) * 10000
        fits.Push(side + ahead)
        if (side + ahead > top && side > 7 && ahead > 7)
            top := side + ahead, best := i, s1 := ATan2(v2, v1) / 6.283185307, a1 := ATan2(v4, v3) / 6.283185307
    }
    if (!best || top < 28) {
        weak++
        return
    }
    if (far.Length > 20) {              ; every distance tried: it has to stand out clearly
        for i, f in fits
            if (Abs(i - best) > 2 && f > top * 0.6)
                return weak++
        if (top < 45)
            return weak++
    }
    weak := 0, GridAt := A_TickCount, GridFit := top
    if (!Hopping && Lens.hop = 0)
        CamFar += (far[best][1] - CamFar) * (far.Length > 20 ? 1 : 0.4)
    global GridSide := s1 - Round(s1 - 0.5) - 0.5, GridAhead := a1 - Round(a1 - 0.5) - 0.5, GridUp := 0.9 + far[best][1] * Lens.s + far[best][2], GridBack := far[best][1] * Lens.c
    if !Here
        return
    dx := Here.wide - s1 - x, dy := Here.long - a1 - y
    dx -= Round(dx), dy -= Round(dy)
    x += dx, y += dy, PosX += dx, PosY += dy
}
ATan2(y, x) => DllCall("msvcrt\atan2", "double", y, "double", x, "cdecl double")
LoadGridCode() {
    global GridCode
    text := ""
    text .= "8w8e+kFXQVZBVUFUVVdWU0iB7DgBAABIY4QkuAEAAEiLvCSgAQAADym0JJAAAABIi5wkqAEAAA8pvCSgAAAARA8phCSwAAAARA8pjCTAAAAARA8plCTQ"
    text .= "AAAARA8pnCTgAAAARA8ppCTwAAAARA8prCQAAQAARA8ptCQQAQAARA8pvCQgAQAAhcAPju0EAABJicxEicFIweAEQYnXRY2pav///0yLhCSwAQAASI23"
    text .= "ACAAAEUx9o2pOP///0iLlCTAAQAATAHATYnBSYnYRInzSImEJIgAAABFie5Fif1Jif+J70iJ9Q8fAPJBDyxwWPJBDxAp8kUPLFBI8kUPEFEI8kEPEEgo"
    text .= "hfYPjk8EAADyQQ8QWCDyRQ8QYFAxyWZBDyjiSIlUJHDyQQ8QUEBEiepmRA8owWZEDyjLiZwkhAAAAGZFDyjURInzTIlMJHhBif5mRA8o+UUx2/IPEVwk"
    text .= "CPJED1nNZkQPKPHyQQ8QeBjyQQ8QWDDyDxFMJBhMiedmRA8o2fIPEUwkOGZEDyjhZkkPfs1mRA8o7PIPEUwkMPIPEUwkKPIPEUwkIPIPEWwkEOsLg8EB"
    text .= "Oc4PhC0CAABmD+/tZkEPKOVmDyjH8g8q6fIPWeryQQ9Y6vIPWOXyD1nE8kEPWMFmDy/Yd8jyDxB0JBDyD1lkJAjyQQ8QSBDyD1n38g9c9PIPWfHyD17w"
    text .= "8kEPWHAI8kQPLM5Bg/lkfpVEOct+kPJBDxBgYPIPWOzyD1ns8g8sxSX/AwAA8kEPECzH8g8QdMUA8g8RbCRA8g8RdCRIRYXSD45Y////RA+vyom0JIAA"
    text .= "AADyQQ8QKDHA8kQPEWwkaPJEDxBsJEjyQQ8QcDjyRA8RVCRQ8kQPEFQkQPIPEXwkWIlcJEBMicNBidDyRA8RTCRgDx9EAABmD+//ZkQPKMnyDyr48g9Z"
    text .= "+vIPWP7yRA9Zz/JED17I8kQPWM3yQQ8s0YH6DgEAAA+OwwAAAEE51g+OugAAAPIPWPxEAcryRQ9Y2kGDwwFIY9LyRQ9Y5fJED1jDixSX8g9Z/PIPLPeB"
    text .= "5v8DAADyRQ8QDPfyDxB89QAPtvZBifSJ1sHuEPJFD1j58kQPWPdAD7b2g8YSRDnmfV8PttKDwhJEOeJ9VPIPWHwkKPJED1hMJCDyDxF8JCjyDxB8JDDy"
    text .= "RA8RTCQg8kEPWPryDxF8JDDyDxB8JDjyQQ9Y/fIPEXwkOPIPEHwkGPIPWPvyDxF8JBgPH4QAAAAAAIPAAUE5wg+F/P7//4u0JIAAAACDwQFEicLyRA8Q"
    text .= "VCRQSYnY8g8QfCRYi1wkQPJEDxBMJGDyRA8QbCRoOc4Phdj9//8PH0QAAGZJD27NQYnVSItUJHBJifxmRQ8o60SJ90yLTCR4QYneZkUPKN+LnCSEAAAA"
    text .= "8g8RShjyDxFKEPIPEUoI8g8RCvIPEUogQYH73AUAAA+OlAAAAPIPEFwkGPJBDxBAaPIPWcNmQQ8vwHZ98kEPXthmQQ8ow/IPEEwkIPIPWcPyDxFaIPIP"
    text .= "XMhmQQ8oxvIPWcPyQQ9eyPIPEQryDxBMJCjyD1zIZkEPKMXyD1nD8kEPXsjyDxFKCPIPEEwkMPIPXMhmQQ8oxPIPWcPyQQ9eyPIPEUoQ8g8QTCQ48g9c"
    text .= "yPJBD17I8g8RShhEOdtBD0zbSYPBEEiDwihMOYwkiAAAAA+F/vv//0GJ3g8otCSQAAAARInwDyi8JKAAAABEDyiEJLAAAABEDyiMJMAAAABEDyiUJNAA"
    text .= "AABEDyicJOAAAABEDyikJPAAAABEDyisJAABAABEDyi0JBABAABEDyi8JCABAABIgcQ4AQAAW15fXUFcQV1BXkFfw/IPEUoYRTHb8g8RShDyDxFKCPIP"
    text .= "EQryDxFKIOlR////RTH26Wn///8="
    GridCode := LoadCode(text)
}
; Takes one look at the field. Returns tokens as {side, ahead} in tiles from you, remembers how much
; grass is in each direction, and corrects your position from the edges of the field.
LookAround() {
    global Grass
    static room := 0, found := Buffer(80 * 20), work := 0, sides := Buffer(48, 0), lim := Buffer(20, 0)
    if !ScanCode
        LoadTokenCode()
    UpdateWindow(), SetGeometry(), Track(0)
    cells := (windowWidth // 4 + 1) * (windowHeight // 4 + 1)
    if (cells != room)
        work := Buffer(cells * 36), room := cells
    list := []
    taken := NowMs()
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    Track(0)
    seen := PosAt(taken - ScreenLag), seenX := seen.x, seenY := seen.y, SetGeometry(taken - ScreenLag)      ; where you were in this picture
    if (FieldLocked && A_TickCount - MoveReadAt >= 32 && windowHeight >= offsetY+86) {
        strip := Gdip_CloneBitmapArea(bmp, 0, offsetY+48, windowWidth, 38)
        if strip {
            try nextSpeed := ReadMoveIcons(strip)
            finally Gdip_DisposeImage(strip)
            global LastSpeed := nextSpeed
        }
    }
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    if (Here && Cam = RouteCam || !Here && FieldLocked)
    {
        GridLock(scan0, stride, &seenX, &seenY)
        if (Here && A_TickCount - GridAt < 15)
            FlowerLook(scan0, stride, &seenX, &seenY), EnvWatch(scan0, stride, &seenX, &seenY)
        SetGeometry(taken - ScreenLag)
    }
    DllCall(EdgeCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "ptr", work, "ptr", sides, "ptr", Geo)
    Grass := Map()
    row := windowWidth // 4 + 1
    for keys, v in Map("w", [0, 1], "wd", [0.7, 0.7], "d", [1, 0], "sd", [0.7, -0.7], "s", [0, -1], "sa", [-0.7, -0.7], "a", [-1, 0], "wa", [-0.7, 0.7])
        ; straight ahead is hidden behind you, so look past you on both sides
        Grass[keys] := keys = "w" ? Max(GrassAt(work, row, -1.6, 3.4), GrassAt(work, row, 1.6, 3.4)) : GrassAt(work, row, v[1] * 2.6, v[2] * 2.6)
    see := []
    loop 4
        o := (A_Index - 1) * 12, see.Push({far: NumGet(sides, o, "int") / 1000, lines: NumGet(sides, o + 4, "int"), off: NumGet(sides, o + 8, "int") / 1000})
    if (Here && Here.HasProp("shade") && see[3].lines)
        see[3].far += Here.shade
    ; The shadow of a giant rose or tree takes all the green out of the grass, and then the field seems to end there.
    ; So: is it simply dark and gray behind that edge? Then it can't tell us that we're somewhere completely different.
    for i, e in see {
        e.dark := 0
        if e.lines
            loop 7 {
                o := (A_Index - 4) * 1.4, d := e.far + 1.3
                p := i = 1 ? ToScreen(d, o) : i = 2 ? ToScreen(-d, o) : i = 3 ? ToScreen(o, d) : ToScreen(o, -d)
                if (p[1] < 4 || p[2] < 4 || p[1] > windowWidth - 4 || p[2] > windowHeight - 4)
                    continue
                v := Rgb(NumGet(scan0 + p[2] * stride + p[1] * 4, "uint") & 0xFFFFFF), most := Max(v[1], v[2], v[3])
                e.dark += most > 14 && most < 78 && most - Min(v[1], v[2], v[3]) < 24
            }
        e.dark := e.dark >= 4
    }
    global LastSee := see
    if !Here
        FindGrass(work, row)
    else {
        if FieldLocked
            WatchBump(scan0, stride)
        Relocate(see, seenX, seenY)
        if FieldLocked
            WatchSpin(scan0, stride), WatchView(), WatchEdges()
        LookForMobs(scan0, stride), HopTick()
        ; only look for tokens inside the field
        for v in [-Here.wide - PosX + 0.6, Here.wide - PosX - 0.6, -Here.long - PosY + 0.6, Here.long - PosY - 0.6, Lens.back]
            NumPut("int", Round(v * 1000), lim, (A_Index - 1) * 4)
        n := !TokenBrain ? 0 : DllCall(ScanCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight
            , "ptr", work, "ptr", found, "ptr", Geo, "ptr", lim, "ptr", TokenBrain, "int", 0, "ptr", 0, "int")
        loop n {
            o := (A_Index - 1) * 20, x := NumGet(found, o, "int") * 4, y := NumGet(found, o + 4, "int") * 4
            if (!SawThrough && S["HudCorner"] = "Bottom left" && x < 330 && y > windowHeight - 160)     ; that's our own card
                continue
            spot := ToField(x, y, 0.7)
            spot.x := seenX + spot.side, spot.y := seenY + spot.ahead, spot.px := x, spot.py := y
            spot.kind := KINDS[NumGet(found, o + 12, "int")]
            spot.sure := 1, spot.wide := spot.tall := 0.36
            spot.radius := Max(10, NumGet(found, o + 8, "int") * 4 + 3)
            list.Push(spot)
        }
        found2 := 0
        if Sight.on {                   ; the AI looks at every picture it can keep up with. Its answers are for the picture before
            if (found2 := AskEyes())
                Remember(found2, found2.at)
            ShowEyes(scan0, stride, seen, list), list := found2 || []
        } else
            Remember(list)
    }
    Gdip_UnlockBits(bmp, &data)
    if (S["Debug"] && Here && !Sight.on)
        SaveSamples(bmp, list)
    Gdip_DisposeImage(bmp)
    if (Running && S["Chams"] = "On" && WinActive(S["Target"]))
        DrawChams(list)
    if FieldLocked {
        static scans := 0, since := 0
        if (!since || A_TickCount - since > 12000)
            since := A_TickCount, scans := 0
        scans++
        if (A_TickCount - since >= 5000) {
            Log(Format("Field scans {:.1f}/s, speed {:.1f}{} correction x{:.2f}", scans*1000/(A_TickCount-since), LastSpeed, SpeedWhy, SpeedFix)
                . (Sight.on ? Format(", token AI {:.1f}/s in {:.0f} ms", Sight.frames * 1000 / (A_TickCount - since), Sight.ms) Format(", screen {:.0f} ms behind", ScreenLag) : ""))
            Sight.frames := 0
            since := A_TickCount, scans := 0
        }
    }
    return list
}
GrassAt(work, row, side, ahead, off := 1, half := 7) {     ; share of grass around a spot, 0 to 1. "off" if it's off screen
    p := ToScreen(side, ahead), x := p[1] // 4, y := p[2] // 4
    if (x - half < 0 || y - half < 0 || x + half >= row - 1 || y + half > windowHeight // 4)
        return off
    sum := 0
    for c in [[half, half, 1], [half, -half, -1], [-half, half, -1], [-half, -half, 1]]
        sum += c[3] * NumGet(work, ((y + c[2]) * row + x + c[1]) * 4, "int")
    share := sum / (4 * half * half)
    return share > 0.93 ? 0 : share         ; a field always has flowers in it. Solid green is a gate or a wall
}
; Not in the field yet: the closest real patch of grass, as {side, ahead}, or 0.
FindGrass(work, row) {
    global Patch := 0
    best := 99
    loop 27 {
        side := A_Index - 14
        loop 21 {
            ahead := A_Index - 7, d := Sqrt(side ** 2 + ahead ** 2)
            if (d >= best || GrassAt(work, row, side, ahead, 0, 4) < 0.25)
                continue
            solid := 0                  ; big enough to be a field
            for v in [[1.5, 0], [-1.5, 0], [0, 1.5], [0, -1.5], [3, 0], [-3, 0], [0, 3], [0, -3]]
                solid += GrassAt(work, row, side + v[1], ahead + v[2], 0, 4) > 0.2
            if (solid >= 4)
                best := d, Patch := {side: side, ahead: ahead, dist: d}
        }
    }
}
; ---------------------------------------------------------------- the token brain
; What each kind is worth. Tabby Love is permanent, so it always wins. Kinds come from the token brain.
global KINDS := ["Honey", "Focus", "Tabby", "Bomb", "Haste", "Ability"]
global WORTH := Map("Honey", 1.2, "Focus", 2.2, "Tabby", 6, "Bomb", 2, "Haste", 2, "Ability", 2)
global HopLog := [], Gone := []
global Tracks := [], Lives := Map(), Target := 0
; How long a kind stays on the ground, in seconds. Starts as a guess and learns from watching.
LifeOf(kind) {
    if Sight.on
        return kind = "Tabby" ? 6 : SIGHT_LIFE.Has(kind) ? SIGHT_LIFE[kind] : 8
    if !Lives.Has(kind)
        Lives[kind] := Number(IniRead(INI, "Tokens", kind " life", 10))
    return Lives[kind]
}
; The real time a kind lies there on your account: your bees and gear can make it longer. Three out of four watched ones were gone by then.
global Watched := Map()
LearnLife(kind, age) {
    if (age < 2 || age > 30)
        return
    if !Watched.Has(kind)
        Watched[kind] := StrSplit(IniRead(INI, "TokenTimes", kind, ""), ",")
    list := Watched[kind], list.Push(Round(age, 2))
    if (list.Length > 16)
        list.RemoveAt(1)
    text := ""
    for v in list
        text .= (A_Index > 1 ? "," : "") v
    IniWrite text, INI, "TokenTimes", kind
}
TokenTime(kind) {                       ; seconds from when it drops until it's gone
    if !Watched.Has(kind)
        Watched[kind] := StrSplit(IniRead(INI, "TokenTimes", kind, ""), ",")
    base := SIGHT_LIFE.Has(kind) ? SIGHT_LIFE[kind] : LifeOf(kind), list := Watched[kind]
    if (list.Length < 5)
        return base
    text := ""
    for v in list
        text .= v "`n"
    seen := Number(StrSplit(Sort(RTrim(text, "`n"), "N"), "`n")[Ceil(list.Length * 0.75)])
    return SIGHT_LIFE.Has(kind) ? Max(base, Min(base * 2, seen)) : seen      ; twice as long at most, for duplicated ones
}
; Was this spot already in the picture half a second ago? Then a token showing up there really is new.
InSight(x, y) {
    p := PosAt(NowMs() - 600), at := ToScreen(x - p.x, y - p.y)
    return at[1] > 260 && at[1] < windowWidth - 60 && at[2] > 120 && at[2] < windowHeight - 60
}
; Tokens lie still. If all of them seem to have moved the same way, it was us: pushed, slowed down or sped up.
HoldStill(list, now) {
    global PosX, PosY
    ex := [], ey := []
    for spot in list {
        best := 0, near := 1.5
        for t1 in Tracks
            if (t1.kind = spot.kind && t1.hits >= 3 && now - t1.last < 260 && !t1.at && (d := Abs(t1.x - spot.x) + Abs(t1.y - spot.y)) < near)
                best := t1, near := d
        if best
            ex.Push(spot.x - best.x), ey.Push(spot.y - best.y)
    }
    if (ex.Length < 2)
        return
    mx := Mid(ex), my := Mid(ey), agree := 0
    for i, v in ex
        agree += Abs(v - mx) < 0.3 && Abs(ey[i] - my) < 0.3
    if (agree < 2 || agree < ex.Length * 0.6 || Abs(mx) + Abs(my) < 0.08)
        return
    mx *= 0.7, my *= 0.7, PosX -= mx, PosY -= my
    for spot in list
        spot.x -= mx, spot.y -= my
}
Mid(values) {
    text := ""
    for v in values
        text .= v "`n"
    sorted := StrSplit(Sort(RTrim(text, "`n"), "N"), "`n")
    return Number(sorted[(sorted.Length + 1) // 2]) / 2 + Number(sorted[sorted.Length // 2 + 1]) / 2
}
; Keeps a list of everything seen, with a timer on each. Tokens stay put; damage numbers float off
; and bees fly around, so only things seen twice in the same spot count.
Remember(list, now := A_TickCount) {         ; now: when the picture was taken
    global Tracks, Target
    if Sight.on
        HoldStill(list, now)
    slow := Sight.on ? Sight.lag * 1.6 : 0       ; the AI answers a bit later, so wait that much longer for the next look
    ; Match in field coordinates after Track and Relocate. Give the closest pairs
    ; first choice even when the detector reports a weaker neighbour first.
    buckets := [[],[],[],[],[],[],[],[]]
    for t1 in Tracks
        t1.here := false
    for spot in list {
        spot.matched := false
        for t1 in Tracks {
            elapsed := now - t1.last
            if (elapsed > (t1.at ? 150 : t1.hits < 2 ? 220 : 420) + slow)
                continue
            dx := t1.x - spot.x, dy := t1.y - spot.y
            if (Abs(dx) > 1.2 || Abs(dy) > 1.2)
                continue
            ; A short gap during motion can leave a larger position error.
            same := t1.kind = spot.kind
            drift := same && t1.hits >= 2 && Dirs != "" ? Min(0.3, elapsed * LastSpeed * SpeedFix / 28000) : 0
            d := Sqrt(dx*dx + dy*dy)
            if (d < 0.9 + drift) {
                rank := d + (same ? 0 : 0.23) + (elapsed > 200 ? 0.10 : 0)
                buckets[Min(8, 1 + Floor(rank * 6))].Push([spot, t1])
            }
        }
    }
    for group in buckets {
        for pair in group {
            spot := pair[1], best := pair[2]
            if (spot.matched || best.here)
                continue
            spot.matched := true
            best.wide += (spot.wide - best.wide) * 0.5, best.tall += (spot.tall - best.tall) * 0.35, best.sure := Max(best.sure, spot.sure)
            if (Sight.on && best.hits >= 2 && best.kind = spot.kind && now - best.last < 250)
                LearnLag(spot.x - best.lastX, spot.y - best.lastY, list.vx - best.vx, list.vy - best.vy)
            if Sight.on
                best.vx := list.vx, best.vy := list.vy, best.lastX := spot.x, best.lastY := spot.y
            best.radius := spot.radius, best.px := spot.px, best.py := spot.py
            weight := now - best.last > 120 ? 0.8 : 0.55
            best.x += (spot.x - best.x) * weight, best.y += (spot.y - best.y) * weight
            best.last := now, best.hits++, best.missed := 0, best.here := true
            ; Three consistent alternate faces, not three unrelated mistakes.
            if (spot.kind = best.kind)
                best.other := 0
            else {
                best.other := best.other && best.alternate = spot.kind ? best.other+1 : 1
                best.alternate := spot.kind
                if (best.other >= 3)
                    best.kind := spot.kind, best.other := 0
            }
        }
    }
    i := Gone.Length
    while (i > 0) {                     ; away for good: that's how long it lay there
        g := Gone[i--]
        if (now - g.last < 1800)
            continue
        Gone.RemoveAt(i + 1)
        if (g.hits >= 6 && g.fresh && !g.touched && InSight(g.x, g.y)) {
            age := (g.last - g.first) / 1000 + Min(0.15, Sight.lag / 1000)      ; it dropped a bit before the first look, and was gone a bit after the last
            if Tour.list.Length
                Log("Watched " g.kind ": " Round(age, 2) " s, " g.hits " looks")
            LearnLife(g.kind, age)
        }
    }
    for spot in list {
        if !spot.matched {
            back := 0
            for i, g in Gone
                if (Abs(g.x - spot.x) < 1 && Abs(g.y - spot.y) < 1 && (g.kind = spot.kind || !back))
                    back := g, at1 := i
            if back
                Gone.RemoveAt(at1)
            Tracks.Push({x: spot.x, y: spot.y, lastX: spot.x, lastY: spot.y, vx: Sight.on ? list.vx : 0, vy: Sight.on ? list.vy : 0, sure: spot.sure, wide: spot.wide, tall: spot.tall, kind: spot.kind, px:spot.px, py:spot.py, radius:spot.radius, first: back ? back.first : now, last: now, hits: back ? back.hits + 1 : 1, missed: 0, other: 0, fresh: back ? back.fresh : InSight(spot.x, spot.y), alternate:"", near: 0, tries: 0, at: 0, here: true})
        }
    }
    i := Tracks.Length
    while (i > 0) {
        t1 := Tracks[i], d := Sqrt((t1.x - PosX) ** 2 + (t1.y - PosY) ** 2)
        if (d < 3)                      ; close enough that you may pick it up while running past
            t1.near := now
        if (!t1.here && d > 1.6)        ; right next to you it can be hidden behind you
            t1.missed++
        if (t1.at && now > t1.at && !t1.here && now - t1.last > 150) {     ; we were on it and it's gone: got it
            Stat.tokens++, Tracks.RemoveAt(i)
            if (Target = t1)
                Target := 0
        } else if (t1.hits < 2 ? t1.missed >= 2 || now - t1.last > 220 + slow : now - t1.last > 420 + slow) {
            age := (t1.last - t1.first) / 1000
            if (Sight.on && t1.hits >= 2)           ; bees and flashes hide it for a moment. Don't start its clock again when it's back
                Gone.Push({kind: t1.kind, x: t1.x, y: t1.y, first: t1.first, last: t1.last, hits: t1.hits, fresh: t1.fresh, touched: t1.tries || t1.at || now - t1.near < 1500})
            if (!Sight.on && t1.hits >= 5 && !t1.tries && age < 40) {    ; watched it despawn, so learn from it
                life := LifeOf(t1.kind)
                Lives[t1.kind] := Max(4, Min(40, life + (age - life) * (age > life ? 0.4 : 0.05)))
                IniWrite Round(Lives[t1.kind], 1), INI, "Tokens", t1.kind " life"
            }
            Tracks.RemoveAt(i)
            if (Target = t1)
                Target := 0
        }
        i--
    }
}
; Something that looks like a token but never goes away, like a sprinkler. Remember the spot and leave it alone.
global Fakes := []
NoToken(t1) {
    for i, f in Fakes
        if (Abs(f.x - t1.x) < 0.6 && Abs(f.y - t1.y) < 0.6)
            return (Fakes.RemoveAt(i), Fakes.Push({x: t1.x, y: t1.y, field: Here, at: A_TickCount}))
    Log("Not a token after all: " t1.kind " at " Round(t1.x, 1) ", " Round(t1.y, 1))
    Fakes.Push({x: t1.x, y: t1.y, field: Here, at: A_TickCount})
    if (Fakes.Length > 60)
        Fakes.RemoveAt(1)
}
; Sure enough to walk to, and to show in Chams? One very clear look is enough for the AI, otherwise two.
RealToken(t1) {
    if !Sight.on
        return t1.hits >= 2 && A_TickCount - t1.first >= 120
    if (t1.last - t1.first > LifeOf(t1.kind) * 1500 + 3000)        ; bees and items stretch a token's life by 45% at most
        NoToken(t1)
    for f in Fakes
        if (Abs(f.x - t1.x) < 0.6 && Abs(f.y - t1.y) < 0.6 && f.field = Here && A_TickCount - f.at < 300000)
            return false
    return t1.sure >= (t1.kind = "Ability" ? 0.6 : 0.5) && (t1.hits >= 2 || t1.sure >= 0.75)
}
; Is it worth going for? Value for the time it costs, a bonus for others close to it, and never one
; that will be gone before we get there.
BestToken(place) {
    global Target
    now := A_TickCount, best := 0, bestScore := 0, speed := Max(6, LastSpeed * SpeedFix / 4), part := Room(place)
    for t1 in Tracks {
        age := (now - t1.first) / 1000, life := LifeOf(t1.kind)
        if (t1.at && now - t1.at < 450)  ; just ran over it, so it's in the bag. On to the next
            continue
        if (t1.tries >= 2 || (!t1.here && now - t1.last > 150 + Sight.lag * 2) || !RealToken(t1))
            continue
        if (age > life * 2.5 + 5)       ; no token lies around this long, so it's something else
            continue
        if (InSolid(t1.x, t1.y, 0) || NearDark(t1.x, t1.y))       ; under something, can't get there
            continue
        if (Abs(t1.x) > place.wide * part || Abs(t1.y) > place.long * part)
            continue
        if (Foes.Length && Risky(t1.x, t1.y))
            continue
        dist := Sqrt((t1.x - PosX) ** 2 + (t1.y - PosY) ** 2), time := dist / speed + 0.1
        if (age < life && age + time > life + 0.5)
            continue
        if !WantsToken(t1.kind, dist)
            continue
        gain := TokenWorth(t1.kind)
        if (t1.kind = "Haste" && LastSpeed > S["Speed"] * 1.85)
            gain := 0.8                ; Haste is nearly maxed out already
        for t2 in Tracks
            if (t2 != t1 && t2.here && t2.hits >= 2 && !t2.tries && Abs(t2.x - t1.x) + Abs(t2.y - t1.y) < 4)
                gain += WORTH[t2.kind] * 0.3
        score := gain / (time + 0.2) * (t1 = Target ? 1.5 : 1)    ; don't keep changing its mind
        if (score > bestScore)
            best := t1, bestScore := score
    }
    return Target := best
}
; Saves small pictures of what it takes for tokens, so rare ones can be learned from real ones.
SaveSamples(bmp, list) {
    static last := 0, count := 0
    if (A_TickCount - last < 1500 || count >= 200 || !list.Length)
        return
    last := A_TickCount
    DirCreate "logs\tokens"
    for t in list {
        if (A_Index > 6 || t.px < 40 || t.py < 40 || t.px > windowWidth - 40 || t.py > windowHeight - 40)
            continue
        cut := Gdip_CloneBitmapArea(bmp, t.px - 40, t.py - 40, 80, 80)
        Gdip_SaveBitmapToFile(cut, "logs\tokens\" t.kind "-" Format("{:03}", ++count) ".jpg", 90), Gdip_DisposeImage(cut)
    }
}
; The edges of the field tell where you really are, however fast you run and whatever pushed you.
global FieldSize := [Map(), Map()]
SizeSeen() {                            ; the three sizes seen most, as text, and start over
    global FieldSize
    text := ""
    for i, sizes in FieldSize {
        text .= i = 1 ? "wide" : ", long"
        loop 3 {
            best := "", most := 0
            for size, n in sizes
                if (n > most)
                    best := size, most := n
            if (best = "")
                break
            text .= " " best " (" most ")", sizes.Delete(best)
        }
    }
    FieldSize := [Map(), Map()]
    return text
}
Relocate(see, seenX, seenY) {
    global Target, PosX, PosY, SpeedFix, FixCount, BearNew, CamFar, CamTime, BigOff
    static same := 0, lastRatio := 0, ratioTime := 0
    ; A wall behind you pushes the camera closer, and then everything looks bigger. The field's known width tells how much.
    if (FieldLocked && !Hopping && A_TickCount - GridAt > 1500 && see[1].lines >= 7 && see[2].lines >= 7 && see[1].off <= 0.5 && see[2].off <= 0.5) {
        ratio := 2 * Here.wide / Max(1, see[1].far + see[2].far)
        ; Something standing on the edge makes the field look narrower too, but not by the same amount look after look.
        same := Abs(ratio - lastRatio) < 0.06 ? same + 1 : 0, lastRatio := ratio, ratioTime := A_TickCount
        if (same >= 3 && ratio > 0.6 && ratio < 1.6 && Abs(ratio - 1) > 0.04)
            CamFar := Max(7, Min(CAM_MOST, CamFar * (1 + 0.4 * (ratio - 1)))), lastRatio /= 1 + 0.4 * (ratio - 1)
    } else if (A_TickCount - ratioTime > 3000 && A_TickCount - GridAt > 1500 && CamFar < CAM_FAR)
        CamFar += (CAM_FAR - CamFar) * 0.03     ; no wall behind you anymore
    if (Hopping && S["Debug"] && see[1].lines >= 5 && see[2].lines >= 5 && see[1].off <= 0.5 && see[2].off <= 0.5 && HopLog.Length < 400)
        HopLog.Push(Round(NowMs() - ScreenLag - HopAt) ":" Round(2 * Here.wide / Max(1, see[1].far + see[2].far), 3) ":" Round(Lens.up, 2))
    if (!Hopping && HopLog.Length > 20) {
        text := ""
        for v in HopLog
            text .= v " "
        Log("Hop data " text), HopLog.Length := 0
    }
    if (Tour.list.Length && A_TickCount - GridAt < 250)
        loop 2 {                        ; while testing: how big is this field really, edge to edge?
            a := see[A_Index * 2 - 1], b := see[A_Index * 2]
            if (a.lines >= 7 && b.lines >= (A_Index = 2 ? 5 : 7) && a.off <= 0.6 && b.off <= 0.6)
                size := Format("{:.1f}", Round((a.far + b.far) * 2) / 2), FieldSize[A_Index][size] := FieldSize[A_Index].Get(size, 0) + 1
        }
    static far := [0, 0], anchor := [0, 0, 0, 0], heading := [0, 0], votes := [0, 0], sure := [0, 0]     ; sure: when an edge last said we are right
    ok := []
    for e in see
        ok.Push(e.lines >= (A_Index = 4 ? 3 : 5) && e.off <= 1.5)
    ; sides where something big hides the end of the field (Map.ahk, blind): they only count together with the opposite end
    if Here.HasProp("blind")
        for i, way in ["d", "a", "w", "s"]
            if (InStr(Here.blind, way) && see[i].lines < [11, 11, 10, 8][i] && !(ok[i - 1 + 2 * Mod(i, 2)] && Abs(see[i].far + see[i - 1 + 2 * Mod(i, 2)].far - 2 * (i < 3 ? Here.wide : Here.long)) <= 1.5))
                ok[i] := false
    spots := [Middle(ok[1], see[1].far, ok[2], see[2].far, "wide", seenX)
        , Middle(ok[3], see[3].far, ok[4], see[4].far, "long", seenY)]
    if (FixCount < 0)
        FixCount := 0, sure := [0, 0], far := [0, 0], anchor := [OdoX, OdoY, seenX, seenY], votes := [0, 0], heading := [0, 0]
    loop 2 {
        real := spots[A_Index], half := HalfSize(A_Index = 1 ? "wide" : "long")
        if (real = "" || Abs(real) > half + 2) {
            votes[A_Index] := 0, far[A_Index] := 0
            continue
        }
        off := real - (A_Index = 1 ? seenX : seenY)
        if (A_TickCount - KnowSpot < 5000 && Abs(off) > (A_TickCount - KnowSpot < 400 ? 0.1 : 7)) {     ; just turned back from a spin: we were never somewhere else
            votes[A_Index] := 0, far[A_Index] := 0
            continue
        }
        both := ok[A_Index*2-1] && ok[A_Index*2] && Abs(see[A_Index*2-1].far + see[A_Index*2].far - 2*half) <= 2
        ; on our own map we don't need edges. Only while the map isn't complete yet they may say how it lies in the field
        if (OnMap() && (Garden().exact[A_Index] || Round(off) < Garden().room[A_Index][1] || Round(off) > Garden().room[A_Index][2])) {
            votes[A_Index] := 0, far[A_Index] := 0, FixCount++
            continue
        }
        ; Saw the flowers a moment ago and know them well? Then no edge tells us we're somewhere else: the flowers find the spot back themselves
        if (Abs(off) > 2.5 && A_TickCount - Flower.at < 20000 && FlowersRule()) {
            votes[A_Index] := 0, far[A_Index] := 0
            continue
        }
        if (Abs(off) < 1.2)
            sure[A_Index] := A_TickCount
        ; A giant mushroom or its shadow ends the grass too. One end alone may not throw us far off when we just knew better,
        ; and no flight lands more than 7 beside the middle
        else if (!both && Abs(off) > 3 && FixCount >= 6 && (FieldLocked ? A_TickCount - sure[A_Index] < 1500 : Abs(off) > 7)) {
            votes[A_Index] := 0, far[A_Index] := 0
            continue
        }
        if (Abs(off) > 2.5 && (A_Index = 1 ? ok[1] && see[1].dark || ok[2] && see[2].dark : ok[3] && see[3].dark || ok[4] && see[4].dark)) {
            votes[A_Index] := 0, far[A_Index] := 0
            continue
        }
        if FieldLocked {
            ; Track() moves the player. Only realign when successive scans agree
            ; on the error, not the player's changing absolute position.
            i := A_Index, j := i * 2
            paired := ok[j-1] && ok[j] && Abs(see[j-1].far + see[j].far - 2*half) <= 2
            clear := A_Index = 1 ? (ok[1] && see[1].lines >= 8 || ok[2] && see[2].lines >= 8) : (ok[3] && see[3].lines >= 7 || ok[4] && see[4].lines >= 6)
            if (A_TickCount - GridAt < 500) {       ; locked on the flowers: only whole flowers can be wrong
                off := Abs(off) < 0.75 ? 0 : Round(off)
                if !off {
                    votes[i] := 0, far[i] := 0, FixCount++
                    continue
                }
            }
            if (Abs(off) < 0.3 || (!paired && Abs(off) > 3 && !clear)) {
                votes[i] := 0, far[i] := 0
                continue
            }
            votes[i] := off * far[i] > 0 && Abs(off - far[i]) <= (Abs(off) > 3 ? 1.3 : 0.65) ? votes[i]+1 : 1
            far[i] := off
            ; Far off is still true when look after look says the same. Ignoring that once left us 12 flowers off, at the cliff.
            big := Abs(off) > 3
            ; The real end of a field shows in nearly every line of sight. A big flower in front of you covers only some.
            whole := i = 1 ? Max(see[1].lines, see[2].lines) >= 9 : see[3].lines >= 8 || see[4].lines >= 6
            if (votes[i] < (FixCount < 6 && (paired || clear) ? 3 : big ? (Abs(off) > 6 && !paired ? (whole ? 12 : 30) : !paired && !whole ? 10 : 5) : paired ? 2 : 3))
                continue
            if (big && FixCount >= 6 && A_TickCount - CamChecked > 1500 && !OnMap()) {         ; or did the camera get turned? Look at that first
                CamTime := 0, BigOff := Abs(off)
                continue
            }
            votes[i] := 0
            if big && !OnMap() && Swapped(i, off)
                continue
            if big
                Log("Position was off by " Round(off, 1) (i = 1 ? " sideways" : " ahead") ", fixed"), Target := 0
            else
                off := A_TickCount - GridAt < 500 ? off : Max(-1.5, Min(1.5, off * (paired ? 0.65 : 0.5)))
            if (OnMap() && Round(off))
                ShiftGarden(Garden(), i, Round(off))
            ; Keep prior sightings in the corrected coordinate system.
            if Sight.pose               ; the picture the AI is still looking at too
                i = 1 ? Sight.pose.x += off : Sight.pose.y += off
            for group in [Tracks, Foes, Fakes]
                for item in group {
                    if (i = 1)
                        item.x += off
                    else
                        item.y += off
                    if item.HasProp("lastX")
                        i = 1 ? item.lastX += off : item.lastY += off
                }
        } else if (Abs(off) > 2.5) {
            if (far[A_Index] = 0 || Abs(off - far[A_Index]) > 2) {
                far[A_Index] := off
                continue
            }
        }
        FixCount++
        if (!FieldLocked && A_TickCount - GridAt < 500)
            off := Abs(off) < 0.75 ? 0 : Round(off)
        share := FieldLocked || Abs(off) > 2.5 ? 1 : 0.8
        far[A_Index] := 0
        ; learn your speed on straight runs: how far did we really get compared to what we thought?
        odo := A_Index = 1 ? OdoX : OdoY
        way := A_Index = 1 ? InStr(Dirs, "d") - InStr(Dirs, "a") : InStr(Dirs, "w") - InStr(Dirs, "s")
        way := way > 0 ? 1 : way < 0 ? -1 : 0
        went := odo - anchor[A_Index], got := real - anchor[A_Index + 2]
        if (way != heading[A_Index] || !way || Abs(off) > 2.5 || (FieldLocked && !paired))
            heading[A_Index] := way, anchor[A_Index] := odo, anchor[A_Index + 2] := real
        else if (Abs(went) > 2) {
            if (got / went > 0.5 && got / went < 2.2) {
                weight := FieldLocked ? 0.15 : BearNew > 0 ? 0.8 : 0.35
                SpeedFix := Max(0.9, Min(1.12, SpeedFix * (1 + weight * (got / went - 1))))
                BearNew := Max(0, BearNew - 1), OnBear && KeepFix()
            }
            anchor[A_Index] := odo, anchor[A_Index + 2] := real
        }
        if (A_Index = 1)
            PosX += off * share
        else
            PosY += off * share
    }
}
; After a quarter turn of the camera the two ends of a field disagree, because length and width are swapped: the spot jumps
; back and forth by about twice the difference. Nothing else does that.
global Quarter := false, BigOff := 0
Swapped(i, off) {
    global Quarter, CamTime
    static last := [0, 0], at := [0, 0]
    if DirSure()
        return false
    jump := 2 * Abs(Here.long - Here.wide)
    ; both ends in sight, and together they are as far apart as the other side of the field: only that proves it
    a := LastSee[i * 2 - 1], b := LastSee[i * 2], other := 2 * (i = 1 ? Here.long : Here.wide)
    if (a.lines < 5 || b.lines < 3 || Abs(a.far + b.far - other) > 1.5)
        return false
    if (Abs(off) < Max(6, jump - 4) || jump < 5)
        return false
    again := last[i] * off < 0 && A_TickCount - at[i] < 12000, last[i] := off, at[i] := A_TickCount
    if !again
        return false
    last := [0, 0], CamTime := 0
    return Quarter := true
}
Middle(okPlus, plus, okMinus, minus, side, guess) {
    half := HalfSize(side)
    if (okPlus && okMinus && Abs(plus + minus - 2 * half) < 5) {
        global CamFar                   ; both edges in sight: the field's known size gives the exact zoom
        off := 2 * half / (plus + minus)
        if (!FieldLocked && off > 0.8 && off < 1.25)
            CamFar := Max(10, Min(CAM_MOST, CamFar * (1 + 0.2 * (off - 1))))
        return (minus - plus) / 2
    }
    a1 := okPlus ? half - plus : "", b1 := okMinus ? minus - half : ""
    if (a1 = "" || b1 = "")
        return a1 = "" ? b1 : a1
    return Abs(a1 - guess) < Abs(b1 - guess) ? a1 : b1
}
; From the middle to the edge, right where you are. Stump is round, so it gets narrower towards its ends.
HalfSize(side) {
    if !Here.HasProp("round")
        return Here.%side%
    off := side = "wide" ? PosY : PosX
    far := Abs(off) / (side = "wide" ? Here.long : Here.wide)
    return Min(Here.%side%, Max(4, Here.%side% * Sqrt(Max(0, 1.13 - far * far))))
}
; Once the map of the field is complete, only the map says where it ends. A giant rose in front of the camera is no edge
EdgeAhead(keys) => MapSure() || Covered() && A_TickCount - Flower.at < 30000 ? MapEdge(keys) : Grass.Has(keys) && Grass[keys] < 0.10

/*
#define SUM(x0,y0,x1,y1) (cum[(y1)*S+(x1)]-cum[(y0)*S+(x1)]-cum[(y1)*S+(x0)]+cum[(y0)*S+(x0)])
(* Distance from you to where the grass ends: right, left, front, back, in 1/1000 tiles, each with its
   number of agreeing lines and their spread. out: 4 x (distance, lines, spread). *)
__attribute__((ms_abi,section(".text.b"))) int edges(const unsigned *px,int pitch,int W,int H,int *cum,int *out,const int *g){
  int w=W/4,h=H/4,S=w+1,E[4][12][3],N[4]; long long k=H;
  for(int x=0;x<=w;x++)cum[x]=0;
  for(int y=0;y<h;y++){int row=0;cum[(y+1)*S]=0;
    for(int x=0;x<w;x++){unsigned c=px[(y*4+2)*pitch+x*4+2];int R=c>>16&255,G=c>>8&255,B=c&255,m=R>B?R:B;
      row+=G>m+18?G>112||(G-m)*100>G*42||G<112:G>45&&G<112&&G>m+7&&(G-m)*100>G*14&&G>R+14;cum[(y+1)*S+x+1]=cum[y*S+x+1]+row;}}
  for(int d=0;d<4;d++){
    int cand[72],ray[72],n=0,r=0;
    for(int o=-6000;o<=6000;o+=1000){
      if(d>1&&o>-2000&&o<2000)continue;
      if(d<2&&o>5000)continue;
      int good=-1,tail=0,sum=0,cnt=0,back=0,need=d==3?2:3;r++;
      for(int t=0;t<=(d<2?17000:d==2?24000:9000);t+=500){
        int s=d==0?t:d==1?-t:o,a=d==2?t:d==3?-t:o;
        long long z=g[0]+(long long)a*g[1]/1000,z1=z-g[1]/2,z2=z+g[1]/2; if(z1<2000)break;
        long long X0=W/2+(s-500LL)*g[4]/z/1000,X1=W/2+(s+500LL)*g[4]/z/1000;
        long long Y0=H/2+(g[2]-(a+500LL)*g[3]/1000)*g[4]/z2/1000,Y1=H/2+(g[2]-(a-500LL)*g[3]/1000)*g[4]/z1/1000;
        if(X0<0||X1>=W-4||Y1>=H-4||Y0<60*k/1009)break;
        #define HIT(l,u,r,b) (X1>(l)&&X0<(r)&&Y1>(u)&&Y0<(b))
        if(HIT(0,0,262,515)||HIT(0,H-149,310,H)||HIT(W/2-270,H-109,W/2+390,H)||HIT(W-190,380,W,570)||HIT(W-360,H-79,W,H))break;
        int x0=X0/4,x1=X1/4,y0=Y0/4,y1=Y1/4;if(x1<x0+2)x1=x0+2;if(y1<y0+1)y1=y0+1;
        int v=SUM(x0,y0,x1,y1);
        if(v*100>92*(x1-x0)*(y1-y0)&&x1-x0>5&&y1-y0>5){if(good>=0&&n<72&&tail<need){cand[n]=good;ray[n++]=r;}break;} (* solid green without flowers: the green gate *)
        (* less than a third of the grass there was on the way: behind a fence there's often another field, that's no grass of ours *)
        int A=(x1-x0)*(y1-y0),p=v*100/A,want=cnt>3&&sum/cnt*45/100>13?sum/cnt*45/100:13;
        if(p>want&&(tail<2||++back>=2)){good=t;tail=back=0;sum+=p;cnt++;}
        else{if(p<=want)back=0;if(++tail==need&&good>=0&&n<72){cand[n]=good;ray[n++]=r;}}
      }
    }
    (* A field ends in a straight line, so where most lines of sight agree. Things in the way end anywhere. All good spots, best first *)
    int m=0;
    for(int i=0;i<n;i++){int c=0,last=-1,mn=99999,mx=0,sm=0;
      for(int k=0;k<n;k++){int e=cand[k]-cand[i];if(e<=500&&e>=-500&&ray[k]!=last){last=ray[k];c++;sm+=cand[k];if(cand[k]<mn)mn=cand[k];if(cand[k]>mx)mx=cand[k];}}
      int v=sm/c,dup=0;for(int k=0;k<m;k++)if(E[d][k][0]-v<=700&&v-E[d][k][0]<=700){dup=1;if(c>E[d][k][1]){E[d][k][0]=v;E[d][k][1]=c;E[d][k][2]=(mx-mn)/2;}}
      if(!dup&&m<12&&c>=(d==3?2:3)){E[d][m][0]=v;E[d][m][1]=c;E[d][m++][2]=(mx-mn)/2;}}
    N[d]=m;
  }
  for(int q=0;q<4;q+=2){
    int size=g[6+q/2],p0=-1,p1=-1,ps=0;
    (* both ends together make the known size of the field: that's no accident *)
    if(size)for(int i=0;i<N[q];i++)for(int k=0;k<N[q+1];k++){int e=E[q][i][0]+E[q+1][k][0]-size,c=E[q][i][1]+E[q+1][k][1];
      if(e<=1300&&e>=-1300&&c>ps&&E[q][i][1]>=4&&E[q+1][k][1]>=(q?2:4)){ps=c;p0=i;p1=k;}}
    (* or the size of the other way across: the camera got turned by a quarter *)
    int alt=g[7-q/2];
    if(!ps&&size&&alt-size>3000||!ps&&size-alt>3000&&alt)for(int i=0;i<N[q];i++)for(int k=0;k<N[q+1];k++){int e=E[q][i][0]+E[q+1][k][0]-alt,c=E[q][i][1]+E[q+1][k][1];
      if(e<=1300&&e>=-1300&&c>ps&&E[q][i][1]>=6&&E[q+1][k][1]>=(q?4:6)){ps=c;p0=i;p1=k;}}
    for(int d=q;d<q+2;d++){int pick=ps?(d==q?p0:p1):-1,top=0;
      if(!ps){for(int i=0;i<N[d];i++)if((!size||E[d][i][0]<=size+1500)&&E[d][i][1]>top)top=E[d][i][1];
        for(int i=0;i<N[d];i++)if((!size||E[d][i][0]<=size+1500)&&E[d][i][1]*10>=top*(size?5:7)&&(pick<0||E[d][i][0]>E[d][pick][0]))pick=i;}
      out[d*3]=pick<0?0:E[d][pick][0];out[d*3+1]=pick<0?0:E[d][pick][1];out[d*3+2]=pick<0?0:E[d][pick][2];}
  }
  return 0;}
(* Locks onto the flowers: they stand exactly one tile apart. For every guess of where the camera is (height, distance) it lays
   that grid over the ground and measures how well it fits and how far it is shifted. k: middle x, y, zoom, cos, sin, 0, 1, -7, .14,
   100, -5, 79, 1024. at: pairs of height and distance. out, for each: fit and shift to the side, fit and shift ahead (cos, sin). *)
__attribute__((ms_abi,section(".text.a"))) int grid(const unsigned*px,int pitch,int W,int H,const double*T,const double*k,const double*at,int m,double*out){
  int nmax=0;const double*C=T,*Sn=T+1024;
  for(int q=0;q<m;q++){double up=at[q*2],back=at[q*2+1],zero=k[5];
    double ga=zero,gb=zero,gc=zero,gd=zero,ta=zero,tb=zero,tc=zero,td=zero,gr=zero,N=zero;int n=0;
    int I=(int)k[9],J=(int)k[11];
    for(int j=0;j<J;j++){double ah=k[10]+k[8]*j,D=back+ah,z=D*k[3]+up*k[4];if(z<k[6])continue;
      int y=(int)(k[1]+k[2]*(up*k[3]-D*k[4])/z);if(y<=100||y>=H-150)continue;
      int ta1=(int)((ah+k[12])*k[12])&1023;double ca=C[ta1],sa=Sn[ta1];
      for(int i=0;i<I;i++){double sd=k[7]+k[8]*i;int x=(int)(k[0]+k[2]*sd/z);if(x<=270||x>=W-200)continue;
        int t=(int)((sd+k[12])*k[12])&1023;double cs=C[t],ss=Sn[t];
        unsigned c=px[y*pitch+x];int R=c>>16&255,G=c>>8&255,B=c&255;
        ta+=cs;tb+=ss;tc+=ca;td+=sa;N+=k[6];n++;
        if(G>R+18&&G>B+18){ga+=cs;gb+=ss;gc+=ca;gd+=sa;gr+=k[6];}}}
    double*o=out+q*5;o[0]=o[1]=o[2]=o[3]=zero;o[4]=zero;
    if(n>1500&&gr*k[13]>N){double f=gr/N;o[0]=(ga-f*ta)/N;o[1]=(gb-f*tb)/N;o[2]=(gc-f*tc)/N;o[3]=(gd-f*td)/N;o[4]=f;}
    if(n>nmax)nmax=n;}
  return nmax;}
(* The token eyes. 1: find things that stand out from the flowers. 2: look at the colors in rings around the middle of
   each one. 3: a small forest of decision trees, trained on real labelled pictures, says if it's a token and which kind.
   out: x, y, radius (in 4 px cells), kind, score. c: work buffer, 9 x cells ints. mode 1 (training): out features only. *)
typedef unsigned char u8; typedef unsigned short u16; typedef long long ll;
#define S1(Q,x0,y0,x1,y1) ((Q)[(y1)*S+(x1)]-(Q)[(y0)*S+(x1)]-(Q)[(y1)*S+(x0)]+(Q)[(y0)*S+(x0)])
static inline __attribute__((always_inline)) int cl(unsigned c){int r=c>>16&255,g=c>>8&255,b=c&255,mx=r>g?r:g,mn=r<g?r:g,s;if(b>mx)mx=b;if(b<mn)mn=b;s=mx-mn;
 if(g>195&&g>r+45&&g>b+45)return 1; if(g>r+18&&g>b+18)return 0; if(mx<55)return 2; if(mx<95&&s<40)return 3;
 if(s<26&&mx<150)return 4; if(s<26&&mx<205)return 5; if(s<26&&mx<236)return 6; if(s<20)return 7;
 if(r>125&&g*100>r*62&&b*100<r*62&&r>=g)return 8; if(r>150&&g<100&&b<100)return 9; if(b>165&&r<130&&b>g+35)return 10;
 if(g>150&&b>150&&r<150)return 12; if(r>g+30&&r>b+30)return 13; return 11;}
__attribute__((ms_abi,section(".text.t"))) int tok(const unsigned*px,int pitch,int W,int H,int*c,int*out,const int*g,const int*lim,const u8*model,int mode,u8*fout){
 int w=W/4,h=H/4,S=w+1,P=(h+1)*S,n=0,m=0; int*I=c,*J=c+P,*O=c+2*P,*Fl=c+3*P; int*L=c+4*P; int cap=(4*P)/4; (* list: score,x,y,t *)
 for(int x=0;x<=w;x++){I[x]=0;J[x]=0;O[x]=0;Fl[x]=0;}
 for(int y=0;y<h;y++){int a=0,b=0,d=0,e=0;int q=(y+1)*S;I[q]=0;J[q]=0;O[q]=0;Fl[q]=0;
  for(int x=0;x<w;x++){unsigned v=px[(y*4+2)*pitch+x*4+2];int R=v>>16&255,G=v>>8&255,B=v&255,mx=R>G?R:G,mn=R<G?R:G;if(B>mx)mx=B;if(B<mn)mn=B;
   int grass=G>R+18&&G>B+18&&!(G>195&&G>R+45&&G>B+45),white=mn>205&&mx-mn<40,pale=mx>205&&mn>125&&!white,red=R>165&&G<95&&B<95,blue=B>175&&R<115&&B>G+50;
   a+=grass;b+=white||pale;d+=!(grass||white||pale||red||blue);e+=red||blue||pale||white;
   I[q+x+1]=I[q-S+x+1]+a;J[q+x+1]=J[q-S+x+1]+b;O[q+x+1]=O[q-S+x+1]+d;Fl[q+x+1]=Fl[q-S+x+1]+e;}}
 for(int y=h*8/100;y<h*92/100;y++){
  ll den=g[3]+(y*4+2-H/2)*1000LL*g[1]/g[4];if(den<200)continue;ll z=(g[5]-700)*1000LL/den;if(z>32000||z<3000)continue;
  int t=g[4]*25LL/z; (* cells per tile, x100 *) int ah=(z-(ll)(g[5]-700)*g[3]/1000)*1000/g[1]-lim[4]; if(ah<lim[2]||ah>lim[3])continue;
  int r=(30*t+5000)/10000,nn=(16*t+5000)/10000,b=(46*t+5000)/10000,q=150*t/10000; if(r<2)r=2;if(nn<1)nn=1;if(b<3)b=3;
  if(y-b<0||y+b+1>h)continue; if(q>y)q=y;if(q>h-y-1)q=h-y-1;
  int a1=(2*r+1)*(2*r+1),a2=(2*nn+1)*(2*b-1),a3=(2*b+1)*(2*b+1);
  for(int x=b;x<w-b-1;x++){ if(x*4<=W*13/100||x*4>=W*93/100)continue;
   ll sd=(x*4+2-W/2)*z*1000/g[4];if(sd<lim[0]||sd>lim[1])continue;if(sd>-900&&sd<900&&ah>-900&&ah<1500)continue;
   int d1=S1(O,x-r,y-r,x+r+1,y+r+1)*1000/a1,d2=S1(O,x-nn,y-b+1,x+nn+1,y+b)*1000/a2-50,gr=S1(I,x-b,y-b,x+b+1,y+b+1)*1000/a3+S1(J,x-b,y-b,x+b+1,y+b+1)*1000/a3;
   int sc=d1>d2?d1:d2; if(gr<100&&d1>200&&sc<720-gr)sc=720-gr; if(sc<=620)continue;
   int xl=x-q<0?0:x-q,xr=x+q+1>w?w:x+q+1,ar=(2*q+1)*(xr-xl),f=S1(Fl,xl,y-q,xr,y+q+1)*100/ar,i=S1(I,xl,y-q,xr,y+q+1)*100/ar;
   if(f<=17||i<=10||f+i<=52)continue; if(m<cap){int*o=L+4*m++;o[0]=sc;o[1]=x;o[2]=y;o[3]=t;}}}
 for(int k=0;k<70;k++){int best=-1,bs=0;for(int i=0;i<m;i++)if(L[i*4]>bs)bs=L[i*4],best=i;if(best<0)break;
  int X=L[best*4+1],Y=L[best*4+2],t=L[best*4+3];int rr=(62*t/100)*(ll)(62*t/100)/10000;int j=0;
  for(int i=0;i<m;i++){int dx=L[i*4+1]-X,dy=L[i*4+2]-Y;if(dx*dx+dy*dy>rr){if(j!=i){L[j*4]=L[i*4];L[j*4+1]=L[i*4+1];L[j*4+2]=L[i*4+2];L[j*4+3]=L[i*4+3];}j++;}}m=j;
  (* colors in 11 areas around it *)
  int cnt[11][14],eg[11],ar[11];for(int i=0;i<11;i++){for(volatile int j2=0;j2<14;j2++)cnt[i][j2]=0;eg[i]=0;ar[i]=0;}
  int cx=X*4+2,cy=Y*4+2,T=t*4;u8 prev=99;
  for(int v=0;v<24;v++)for(int u=0;u<24;u++){int U=(2*u-23)*75/2,V=(2*v-23)*75/2; (* thousandths of a tile *) int xx=cx+U*T/100000,yy=cy+V*T/100000;
   if(xx<0)xx=0;if(xx>=W)xx=W-1;if(yy<0)yy=0;if(yy>=H)yy=H-1;int k2=cl(px[yy*pitch+xx]),ed=u&&k2!=prev;prev=k2;
   int d=U*U+V*V,au=U<0?-U:U,av=V<0?-V:V;
   #define PUT(i) {cnt[i][k2]++;eg[i]+=ed;ar[i]++;}
   if(d<32400)PUT(0) else if(d<129600)PUT(1) else if(d<291600)PUT(2) else if(d<518400)PUT(3) else if(d<810000)PUT(4)
   if(au<160&&av<500)PUT(5) if(au<500&&av<220)PUT(6) if(V<-350&&au<350)PUT(7) if(V>350&&au<350)PUT(8) if(U<-400&&av<350)PUT(9) if(U>400&&av<350)PUT(10)}
  u8 F[168];int p=0;for(int i=0;i<11;i++)for(int j2=0;j2<14;j2++)F[p++]=cnt[i][j2]*255/ar[i];for(int i=0;i<11;i++)F[p++]=eg[i]*255/ar[i];
  if(mode){for(volatile int i=0;i<165;i++)fout[n*165+i]=F[i];int*o=out+5*n++;o[0]=cx;o[1]=cy;o[2]=T;o[3]=0;o[4]=bs;continue;}
  (* model: u16 trees, then for every tree u16 nodes and its nodes: feature, limit, left, right. A leaf has feature 255 *)
  int sum[7];for(volatile int i=0;i<7;i++)sum[i]=0;const u16*M=(const u16*)model;int nt=M[0],thr=M[1];const u16*Q=M+2;
  for(int a=0;a<nt;a++){int cntn=Q[0];const u8*N=(const u8*)(Q+1);int i=0;for(;;){const u8*e=N+i*6;if(e[0]==255){sum[0]+=e[1];sum[e[2]]+=e[3];break;}i=F[e[0]]<=e[1]?*(const u16*)(e+2):*(const u16*)(e+4);}Q+=1+cntn*3;}
  int score=sum[0]*100/(nt*255); if(score<thr)continue; int kind=1;for(int i=2;i<7;i++)if(sum[i]>sum[kind])kind=i;
  if(n<80){int*o=out+5*n++;o[0]=X;o[1]=Y;o[2]=(36*t+5000)/10000;o[3]=kind;o[4]=score;}
 }
 return n;}
*/
