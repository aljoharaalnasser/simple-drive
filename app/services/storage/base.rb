module Storage # each backend must implement its own version of these 3 methods 
    #its like an abstract class in java 
  class Base
    def store(key, data)
      raise NotImplementedError
    end

    def retrieve(key)
      raise NotImplementedError
    end

    def delete(key)
      raise NotImplementedError
    end
  end
end